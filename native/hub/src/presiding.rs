//! Flutter owns the offline copy. Add its revisions to the private outgoing
//! snapshot, including on startup before the Presiding page has been opened.
//! This works with the published core as well as the newer server merge.
use rusqlite::{Connection, OpenFlags, params};
use std::{collections::BTreeMap, path::Path};

type Records = BTreeMap<String, (String, String)>;

pub fn prepare(path: &Path, json: &str) -> anyhow::Result<()> {
    let rows: Records = serde_json::from_str(json)?;
    let mut db = Connection::open(path)?;
    let tx = db.transaction()?;
    tx.execute_batch(
        "CREATE TABLE IF NOT EXISTS presiding_services(
            id TEXT PRIMARY KEY, revision TEXT NOT NULL, document TEXT NOT NULL
         );
         DELETE FROM presiding_services;",
    )?;
    for (id, (revision, document)) in rows {
        tx.execute(
            "INSERT INTO presiding_services(id,revision,document) VALUES (?1,?2,?3)",
            params![id, revision, document],
        )?;
    }
    tx.commit()?;
    Ok(())
}

pub fn received(path: &Path, sent: &str) -> anyhow::Result<String> {
    let uploaded: Records = serde_json::from_str(sent)?;
    let db = Connection::open_with_flags(path, OpenFlags::SQLITE_OPEN_READ_ONLY)?;
    let mut merged = Records::new();
    if db.table_exists(None, "presiding_services")? {
        let mut stmt = db.prepare("SELECT id, revision, document FROM presiding_services")?;
        for row in stmt.query_map([], |r| Ok((r.get(0)?, (r.get(1)?, r.get(2)?))))? {
            let (id, value) = row?;
            merged.insert(id, value);
        }
    }
    // Old servers can return a successful snapshot while ignoring this table.
    for (id, (revision, document)) in uploaded {
        let stored = merged
            .get(&id)
            .is_some_and(|(rev, doc)| rev > &revision || (rev == &revision && doc == &document));
        anyhow::ensure!(
            stored,
            "Presiding changes remain on this device. Update and restart haqor-sync-server to sync them."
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
        assert!(received(&path, sent).is_err());
        prepare(&path, sent)?;
        assert_eq!(received(&path, sent)?, sent);
        prepare(&path, "{}")?;
        assert!(received(&path, sent).is_err());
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
                prepare(&path, json)?;
                let (reply, _) = crate::sync_client::post_snapshot(
                    &[format!("http://{address}")],
                    None,
                    token,
                    &fs::read(path)?,
                )
                .map_err(anyhow::Error::msg)?;
                let download = dir.join("received.db");
                fs::write(&download, reply)?;
                received(&download, json)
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
}
