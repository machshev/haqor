//! Records Flutter owns, each a document with a revision: Presiding's
//! meetings, and the diary's duties and talk notes. Add their revisions to the private outgoing
//! snapshot, including on startup before the Presiding page has been opened.
//! This works with the published core as well as the newer server merge.
use rusqlite::{Connection, OpenFlags, params};
use std::{collections::BTreeMap, path::Path};

type Records = BTreeMap<String, (String, String)>;

pub const PRESIDING: &str = "presiding_services";
pub const DIARY: &str = "diary_records";

pub fn prepare(path: &Path, table: &str, json: &str) -> anyhow::Result<()> {
    let rows: Records = serde_json::from_str(json)?;
    let mut db = Connection::open(path)?;
    let tx = db.transaction()?;
    tx.execute_batch(&format!(
        "CREATE TABLE IF NOT EXISTS {table}(
            id TEXT PRIMARY KEY, revision TEXT NOT NULL, document TEXT NOT NULL
         );
         DELETE FROM {table};"
    ))?;
    for (id, (revision, document)) in rows {
        tx.execute(
            &format!("INSERT INTO {table}(id,revision,document) VALUES (?1,?2,?3)"),
            params![id, revision, document],
        )?;
    }
    tx.commit()?;
    Ok(())
}

pub fn received(path: &Path, table: &str, sent: &str) -> anyhow::Result<String> {
    let uploaded: Records = serde_json::from_str(sent)?;
    let db = Connection::open_with_flags(path, OpenFlags::SQLITE_OPEN_READ_ONLY)?;
    let mut merged = Records::new();
    if db.table_exists(None, table)? {
        let mut stmt = db.prepare(&format!("SELECT id, revision, document FROM {table}"))?;
        for row in stmt.query_map([], |r| Ok((r.get(0)?, (r.get(1)?, r.get(2)?))))? {
            let (id, value) = row?;
            merged.insert(id, value);
        }
    }
    // Old servers can return a successful snapshot while ignoring this table.
    // The same revision with another document is stored: an app from another
    // version wrote the record its own way, which is no edit.
    for (id, (revision, _)) in uploaded {
        let stored = merged.get(&id).is_some_and(|(rev, _)| rev >= &revision);
        anyhow::ensure!(
            stored,
            "{} remain on this device. Update and restart haqor-sync-server to sync them.",
            if table == PRESIDING {
                "Orders of service"
            } else {
                "Your duties and talk notes"
            }
        );
    }
    Ok(serde_json::to_string(&merged)?)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn presiding_round_trip_and_old_server_detection() -> anyhow::Result<()> {
        let path = std::env::temp_dir().join(format!("presiding-{}.db", std::process::id()));
        let sent = r#"{"meeting":["100-a","{\"items\":[]}"],"removed":["200-b",""]}"#;
        Connection::open(&path)?.execute_batch("CREATE TABLE IF NOT EXISTS meta(key TEXT)")?;
        assert!(received(&path, PRESIDING, sent).is_err());
        prepare(&path, PRESIDING, sent)?;
        assert_eq!(received(&path, PRESIDING, sent)?, sent);
        // Another version of the app wrote the same revision its own way.
        let kept = r#"{"meeting":["100-a","{}"],"removed":["200-b",""]}"#;
        prepare(&path, PRESIDING, kept)?;
        assert_eq!(received(&path, PRESIDING, sent)?, kept);
        prepare(&path, PRESIDING, r#"{"meeting":["099-a","{}"]}"#)?;
        assert!(received(&path, PRESIDING, sent).is_err());
        prepare(&path, PRESIDING, "{}")?;
        assert!(received(&path, PRESIDING, sent).is_err());
        std::fs::remove_file(path)?;
        Ok(())
    }

    // Run with HAQOR_SYNC_SERVER_BIN pointing at the sibling server build.
    #[test]
    #[ignore = "requires a built haqor-sync-server"]
    fn presiding_over_loopback() -> anyhow::Result<()> {
        use std::{fs, net::TcpListener, process::Command, time::Duration};
        let dir = std::env::temp_dir().join(format!("presiding-loopback-{}", std::process::id()));
        fs::create_dir(&dir)?;
        let address = TcpListener::bind("127.0.0.1:0")?.local_addr()?;
        let token = "test-presiding-loopback";
        let mut server = Command::new(std::env::var("HAQOR_SYNC_SERVER_BIN")?)
            .args([
                "--bind",
                &address.to_string(),
                "--token",
                token,
                "--progress",
            ])
            .arg(dir.join("server.db"))
            .spawn()?;
        let result = (|| -> anyhow::Result<()> {
            for _ in 0..100 {
                if std::net::TcpStream::connect(address).is_ok() {
                    break;
                }
                std::thread::sleep(Duration::from_millis(20));
            }
            let exchange = |device: &str, json: &str| -> anyhow::Result<String> {
                let path = dir.join(device);
                let db = Connection::open_in_memory()?;
                db.execute(
                    "ATTACH DATABASE ?1 AS progress",
                    [path.to_string_lossy().as_ref()],
                )?;
                haqor_core::tutor::init_progress_schema(&db)?;
                drop(db);
                prepare(&path, PRESIDING, json)?;
                let (reply, _) = crate::sync_client::post_snapshot(
                    &[format!("http://{address}")],
                    None,
                    token,
                    &fs::read(path)?,
                )
                .map_err(anyhow::Error::msg)?;
                let download = dir.join("received.db");
                fs::write(&download, reply)?;
                received(&download, PRESIDING, json)
            };
            let plan = r#"{"meeting":["100-a","{\"name\":\"Lecture\"}"]}"#;
            let done = r#"{"meeting":["101-b","{\"name\":\"Lecture\",\"completed\":true}"]}"#;
            anyhow::ensure!(exchange("laptop", plan)? == plan);
            anyhow::ensure!(exchange("phone", "{}")? == plan);
            anyhow::ensure!(exchange("phone", done)? == done);
            anyhow::ensure!(exchange("laptop", plan)? == done);
            Ok(())
        })();
        let _ = server.kill();
        let _ = server.wait();
        fs::remove_dir_all(dir)?;
        result
    }

    /// The app's part of a sync against a real server: the diary is one
    /// learner's own, and a programme is its ecclesia's.
    #[test]
    #[ignore = "requires a built haqor-sync-server"]
    fn diary_and_programme_over_loopback() -> anyhow::Result<()> {
        use std::{fs, net::TcpListener, process::Command, time::Duration};
        let binary = std::env::var("HAQOR_SYNC_SERVER_BIN")?;
        let dir = std::env::temp_dir().join(format!("diary-loopback-{}", std::process::id()));
        fs::create_dir(&dir)?;
        let users = dir.join("users");
        let run = |args: &[&str]| -> anyhow::Result<()> {
            let done = Command::new(&binary)
                .args(args)
                .arg("--users-dir")
                .arg(&users)
                .output()?;
            anyhow::ensure!(done.status.success(), "{done:?}");
            Ok(())
        };
        for learner in ["alice", "bob"] {
            run(&["join", learner, "--no-qr", "--server", "http://127.0.0.1"])?;
        }
        run(&[
            "ecclesia", "bedford", "--name", "Bedford", "--editor", "alice", "--reader", "bob",
        ])?;
        let address = TcpListener::bind("127.0.0.1:0")?.local_addr()?;
        let mut server = Command::new(&binary)
            .args(["--bind", &address.to_string(), "--users-dir"])
            .arg(&users)
            .spawn()?;
        let result = (|| -> anyhow::Result<()> {
            for _ in 0..100 {
                if std::net::TcpStream::connect(address).is_ok() {
                    break;
                }
                std::thread::sleep(Duration::from_millis(20));
            }
            let url = format!("http://{address}");
            let token = |who: &str| fs::read_to_string(users.join(who).join("token"));
            let diary = |who: &str, json: &str| -> anyhow::Result<String> {
                let path = dir.join(who);
                let db = Connection::open_in_memory()?;
                db.execute(
                    "ATTACH DATABASE ?1 AS progress",
                    [path.to_string_lossy().as_ref()],
                )?;
                haqor_core::tutor::init_progress_schema(&db)?;
                drop(db);
                prepare(&path, DIARY, json)?;
                let (reply, _) = crate::sync_client::post_snapshot(
                    std::slice::from_ref(&url),
                    None,
                    token(who)?.trim(),
                    &fs::read(path)?,
                )
                .map_err(anyhow::Error::msg)?;
                let download = dir.join("received.db");
                fs::write(&download, reply)?;
                received(&download, DIARY, json)
            };
            let programmes = |who: &str, json: &str| -> anyhow::Result<serde_json::Value> {
                let answer =
                    crate::sync_client::post_programmes(&url, None, token(who)?.trim(), json)
                        .map_err(anyhow::Error::msg)?;
                Ok(serde_json::from_str(&answer)?)
            };
            let own = r#"{"a":["00000000000000000100-a","{\"type\":\"note\"}"]}"#;
            anyhow::ensure!(diary("alice", own)? == own);
            anyhow::ensure!(diary("alice", "{}")? == own);
            anyhow::ensure!(diary("bob", "{}")? == "{}");

            let plan = r#"{"bedford":{"m":["00000000000000000100-a","{\"kind\":\"lecture\"}"]}}"#;
            programmes("alice", plan)?;
            let read = programmes("bob", r#"{"bedford":{"m":["00000000000000000200-a",""]}}"#)?;
            anyhow::ensure!(read["bedford"]["name"] == "Bedford");
            anyhow::ensure!(read["bedford"]["editor"] == false);
            anyhow::ensure!(read["bedford"]["records"]["m"][1] == r#"{"kind":"lecture"}"#);
            Ok(())
        })();
        let _ = server.kill();
        let _ = server.wait();
        fs::remove_dir_all(dir)?;
        result
    }
}
