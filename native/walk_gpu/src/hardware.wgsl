enable wgpu_ray_query;
@group(0) @binding(4) var scene_as: acceleration_structure;

// Whether anything shown lies between [start] and [dir] * [reach] beyond it.
// What is hidden, and the flames, are left out of what is traced; [mask]
// leaves out the land besides, for what is sunk into it.
fn blocked(start: vec3f, dir: vec3f, reach: f32, mask: u32) -> bool {
    var q: ray_query;
    rayQueryInitialize(
        &q,
        scene_as,
        RayDesc(RAY_FLAG_TERMINATE_ON_FIRST_HIT | RAY_FLAG_FORCE_OPAQUE, mask, 0.0, reach, start, dir),
    );
    rayQueryProceed(&q);
    return rayQueryGetCommittedIntersection(&q).kind != RAY_QUERY_INTERSECTION_NONE;
}
