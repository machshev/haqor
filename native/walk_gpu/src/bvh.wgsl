// Preorder nodes: lower bound and address past this subtree, upper bound
// and leaf size. A leaf contains triples of origin/info and two edges.
struct Word {
    xyz: vec3f,
    tag: u32,
}
@group(0) @binding(4) var<storage, read> tree: array<Word>;

fn intersects(i: u32, start: vec3f, dir: vec3f, reach: f32, mask: u32) -> bool {
    let a = tree[i];
    let e1 = tree[i+1u].xyz;
    let e2 = tree[i+2u].xyz;
    let p = cross(dir,e2);
    let det = dot(e1,p);
    if abs(det) < 1e-8 { return false; }
    let s = start-a.xyz;
    let u = dot(s,p)/det;
    if u < 0.0 || u > 1.0 { return false; }
    let q = cross(s,e1);
    let v = dot(dir,q)/det;
    let t = dot(e2,q)/det;
    if v < 0.0 || u+v > 1.0 || t <= 0.0 || t >= reach { return false; }
    if (mask & 2u) == 0u && (flags_of(a.tag) & (GROUND | TERRAIN)) != 0u { return false; }
    return !is_hidden(a.tag);
}

fn blocked(start: vec3f, dir: vec3f, reach: f32, mask: u32) -> bool {
    let inv = 1.0/select(dir, vec3f(1e-9), abs(dir) < vec3f(1e-9));
    var i = 0u;
    // Each node advances to its children or past the entire subtree.
    // Visit both trees even when the fixed geometry overlaps heavily.
    while i+1u < arrayLength(&tree) {
        let lo = tree[i];
        let hi = tree[i+1u];
        let a = (lo.xyz-start)*inv;
        let b = (hi.xyz-start)*inv;
        let first = min(a,b);
        let last = max(a,b);
        if max(max(first.x,first.y),max(first.z,0.0)) > min(min(last.x,last.y),min(last.z,reach)) {
            i = lo.tag;
            continue;
        }
        i += 2u;
        for (var j = 0u; j < hi.tag; j++) {
            if intersects(i,start,dir,reach,mask) { return true; }
            i += 3u;
        }
    }
    return false;
}
