// Single-hole square pegboard utility hook (KP-6102 style)
// For 10x10 mm square-hole metal pegboard.  Units: mm.
//
// Axes:  X = width, Y = outward from pegboard (pegboard front face is y=0,
//        board occupies y in [-board_t, 0]), Z = up.
// Print: lay on its side (X axis up).  All profiles are YZ extrusions along X,
//        so the silhouette prints flat; pockets are 45-degree drafted so no
//        bridge is longer than ~2 mm.  Export:  openscad -o hook.stl pegboard_hook.scad
//        then rotate 90 deg about Y (or use "lay on side" in the slicer).

$fn = 48;
eps = 0.01;

// ---------- parameters ----------
hole      = 10;     // square hole, nominal
board_t   = 1.6;    // pegboard sheet thickness (adjust to your board)
W         = 30;     // backplate width  (X)
H         = 52;     // backplate height (Z)
plate_t   = 4;      // backplate thickness
standoff  = 2;      // rear rib / lip depth: plate rear face sits at y = standoff
rib_w     = 5;      // central rear alignment rib width
lip_h     = 4;      // top stabilising lip height

arm_len   = 75;     // arm length measured from plate front face
arm_rise  = 8;      // upward angle, degrees
arm_z0    = 26;     // arm centreline height at root
arm_t0    = 10;     // arm thickness at root
arm_t1    = 6;      // arm thickness at tip
arm_w     = 14;     // arm width (X)
tip_up    = 16;     // height of upturned tip above arm end centre

// latch (loop height 8.8 < hole 10 ; width 8 < hole 10)
latch_w   = 8;
leg_t     = 1.6;
hole_zc   = 11;     // height of the board hole centre on the plate
leg_gap   = 5.6;    // inner gap between the two legs
bend_cy   = -4.6;   // y of bend centre
loop_ro   = leg_gap/2 + leg_t;   // 4.4
loop_ri   = leg_gap/2;           // 2.8

py0 = standoff;            // plate rear face  (y)
py1 = standoff + plate_t;  // plate front face (y)

// ---------- helpers ----------
// extrude a YZ-plane 2D shape (u=Y, v=Z) along X from x0 to x1
module yz(x0, x1) {
    translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(x1 - x0) children();
}
// extrude an XZ-plane 2D shape (u=X, v=Z) along Y from y0 to y1
module xz(y0, y1) {
    translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) children();
}

// ---------- body ----------
module backplate() {
    xz(py0, py1) offset(r = 2) offset(delta = -2) translate([-W/2, 0]) square([W, H]);
}

// arm profile in (y,z)
ay1   = py1 + arm_len;                       // arm end (outer face of tip)
zc1   = arm_z0 + arm_len * tan(arm_rise);    // centreline height at end
module arm_profile() {
    offset(r = 1) offset(delta = -1) union() {
        // tapered, upward-angled cantilever
        polygon([[py1 - 1, arm_z0 - arm_t0/2],
                 [ay1,     zc1    - arm_t1/2],
                 [ay1,     zc1    + arm_t1/2 + tip_up],   // upturned 90-degree tip
                 [ay1 - arm_t1, zc1 + arm_t1/2 + tip_up],
                 [ay1 - arm_t1, zc1 + arm_t1/2 - 0.0],
                 [py1 - 1, arm_z0 + arm_t0/2]]);
        // root gusset under the arm
        polygon([[py1 - 1, arm_z0 - arm_t0/2 + 1],
                 [py1 - 1, arm_z0 - arm_t0/2 - 12],
                 [py1 + 20, arm_z0 - arm_t0/2 + 20*tan(arm_rise) + 1]]);
    }
}
module arm() { yz(-arm_w/2, arm_w/2) arm_profile(); }

// ---------- drafted pockets (45 deg walls, no long bridges) ----------
// rear-face pocket: opening w x h at plate rear (y=py0), depth d into plate
module pocket_rear(cx, cz, w, h, d) {
    hull() {
        translate([cx - (w+6)/2, py0 - 3, cz - (h+6)/2]) cube([w + 6, eps, h + 6]);
        translate([cx - (w-2*d)/2, py0 + d, cz - (h-2*d)/2]) cube([w - 2*d, eps, h - 2*d]);
    }
}
// arm underside pocket: opening l (Y) x w (X) at local arm bottom, depth d
function arm_bot(y) = arm_z0 - arm_t0/2 + (y - py1) * ((zc1 - arm_t1/2) - (arm_z0 - arm_t0/2)) / arm_len;
module pocket_under(cy, w, l, d) {
    zb = arm_bot(cy);
    hull() {
        translate([-(w+6)/2, cy - (l+6)/2, zb - 3]) cube([w + 6, l + 6, eps]);
        translate([-(w-2*d)/2, cy - (l-2*d)/2, zb + d]) cube([w - 2*d, l - 2*d, eps]);
    }
}

// ---------- latch ----------
module latch_profile() {
    zA = hole_zc - leg_gap/2 - leg_t / 2;   // centre of lower leg
    zB = hole_zc + leg_gap/2 + leg_t / 2;   // centre of upper leg
    // lower leg: anchored in the plate bottom bar, runs rearward into the hole
    translate([bend_cy, zA - leg_t/2]) square([py1 - bend_cy, leg_t]);
    // upper leg: free, runs forward through the plate cut-out to the thumb tab
    translate([bend_cy, zB - leg_t/2]) square([py1 - 1.0 - bend_cy, leg_t]);
    // U bend at the rear
    translate([bend_cy, hole_zc]) intersection() {
        difference() { circle(r = loop_ro); circle(r = loop_ri); }
        translate([-loop_ro - 1, -loop_ro - 1]) square([loop_ro + 1, 2*loop_ro + 2]);
    }
    // snap barb on the upper leg: ramp faces rear, flat catch faces the board's rear face
    zt = zB + leg_t/2;
    catch_y = -board_t - 0.3;
    polygon([[catch_y - 4, zt - 0.01], [catch_y, zt + 1.6], [catch_y, zt - 0.01]]);
}
module thumb_tab() {
    zB = hole_zc + leg_gap/2 + leg_t / 2;
    // front pad, protrudes 1.7 mm beyond the plate front face, rides inside the cut-out
    yz(-4.5, 4.5) offset(r = 0.8) offset(delta = -0.8)
        translate([py1 - 2.0, zB - leg_t/2]) square([3.7, 8]);
}
module latch() { yz(-latch_w/2, latch_w/2) latch_profile(); thumb_tab(); }

// cut-out around the tab / upper leg (plate bottom bar below z=cut_z0 anchors the lower leg)
cut_z0 = hole_zc - leg_gap/2 - leg_t + 0.0;   // 6.6
cut_z0b = cut_z0 + leg_t;                      // 8.2  (top of lower leg)
module cutout() {
    xz(py0 - eps, py1 + eps) translate([-6, cut_z0b]) square([12, 22 - cut_z0b]);
}

// ---------- assembly ----------
module hook() {
    difference() {
        union() { backplate(); arm(); }
        cutout();
        // rear pockets, separated by a central rib bay and internal ribs (2 mm)
        for (sx = [-1, 1]) {
            pocket_rear(sx * 8.25, 31, 8.5, 10, 1.5);
            pocket_rear(sx * 8.25, 42, 8.5, 8, 1.5);
            pocket_rear(sx * 10.5, 15, 5, 11, 1.5);
        }
        // underside pockets (cored arm) with 4 mm transverse ribs
        for (cy = [36, 54, 69]) pocket_under(cy, 7, cy == 69 ? 10 : 14, 2.4);
    }
    // rear alignment rib (upper) + foot, lip: all flush on the board face (y=0)
    xz(0, py0 + eps) {
        translate([-rib_w/2, 18]) square([rib_w, H - lip_h - 18 + eps]);   // central rib
        translate([-rib_w/2, 0]) square([rib_w, 5]);                         // foot
        translate([-W/2, H - lip_h]) square([W, lip_h]);                     // top lip
    }
    latch();
}

hook();
