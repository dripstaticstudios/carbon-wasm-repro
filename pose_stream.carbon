// Carbon FULL pose core — the whole Demo 1 computePose + blend state machine
// (all 6 actions), following demo1-zig/src/main.zig and the C3 harness script:
// idle x30, wave/duck/dance/bow/stop x30, idle x30, wave x60, duck x60.
// General sin: range reduction + folding + Taylor to x^9 (no Core math exists).
// All literals bound to typed names first (the float-literal wall, RESULTS.md).
// Output: label: then 22 values x10000, comma-separated.
import Core library "io";

fn ToI32(x: f64) -> i32 = "float.convert_int";
fn I2F(x: i32) -> f64 = "int.convert_float";

fn AbsG(x: f64) -> f64 {
  let zero: f64 = 0.0;
  if (x < zero) { return -x; }
  return x;
}

fn SinG(x: f64) -> f64 {
  let pi: f64 = 3.141592653589793;
  let two_pi: f64 = 6.283185307179586;
  let half_pi: f64 = 1.5707963267948966;
  let zero: f64 = 0.0;
  var r: f64 = x;
  while (r >= two_pi) { r -= two_pi; }
  while (r < zero) { r += two_pi; }
  var sign: f64 = 1.0;
  if (r > pi) { sign = -1.0; r -= pi; }
  if (r > half_pi) { r = pi - r; }
  let x2: f64 = r * r;
  var term: f64 = r;
  var sum: f64 = r;
  let six: f64 = 6.0;
  let c120: f64 = 120.0;
  let c5040: f64 = 5040.0;
  let c362880: f64 = 362880.0;
  term = term * x2; sum -= term / six;
  term = term * x2; sum += term / c120;
  term = term * x2; sum -= term / c5040;
  term = term * x2; sum += term / c362880;
  return sum * sign;
}

fn PrintLabel(msg: str) {
  let size: i64 = msg.Size() as i64;
  var i: i64 = 0;
  while (i < size) {
    Core.PrintChar(msg[i]);
    ++i;
  }
}

class PoseCore {
  impl as Core.UnformedInit {}

  fn Make() -> PoseCore {
    returned var c: PoseCore;
    c.action = 0;
    c.frame = 0;
    c.blend = 1.0;
    for (i: i32 in Core.Range(22)) {
      c.pose[i] = 0.0;
      c.prev[i] = 0.0;
      c.target[i] = 0.0;
    }
    return var;
  }

  fn SetAction(ref self, a: i32) {
    if (a == self.action) { return; }
    for (i: i32 in Core.Range(22)) { self.prev[i] = self.pose[i]; }
    self.blend = 0.0;
    if (a <= 5) { self.action = a; } else { self.action = 0; }
    self.frame = 0;
  }

  fn Compute(ref self, t: f64) {
    let cx: f64 = 200.0;
    let c52: f64 = 52.0;
    let c245: f64 = 245.0;
    let c46: f64 = 46.0;
    let c118: f64 = 118.0;
    let c58: f64 = 58.0;
    let c268: f64 = 268.0;
    let c55: f64 = 55.0;
    let c165: f64 = 165.0;
    let c22: f64 = 22.0;
    let c30: f64 = 30.0;
    let c10: f64 = 10.0;
    let c40: f64 = 40.0;
    let c250: f64 = 250.0;
    let c34: f64 = 34.0;
    let c168: f64 = 168.0;
    let c248: f64 = 248.0;
    let c62v: f64 = 62.0;
    let c18v: f64 = 18.0;
    let c14: f64 = 14.0;
    let c8: f64 = 8.0;
    let c6v: f64 = 6.0;
    let c26: f64 = 26.0;
    let k055: f64 = 0.55;
    let k025: f64 = 0.25;
    let k06: f64 = 0.6;
    let k03: f64 = 0.3;
    let k2v: f64 = 2.0;
    let k04: f64 = 0.4;
    let ground: f64 = 320.0;
    var hip_x: f64 = cx;
    var hip_y: f64 = 235.0;
    var lean: f64 = 0.0;
    var head_drop: f64 = 0.0;
    var hand_l_x: f64 = cx - c52;
    var hand_l_y: f64 = 245.0;
    var hand_r_x: f64 = cx + c52;
    var hand_r_y: f64 = 245.0;
    var foot_l_x: f64 = cx - c26;
    var foot_r_x: f64 = cx + c26;
    var crouch: f64 = 0.0;

    let k16: f64 = 1.6;
    let k20: f64 = 2.0;
    let breathe: f64 = SinG(t * k16) * k20;
    hip_y += breathe * k04;

    let a: i32 = self.action;
    if (a == 1) {
      let k90: f64 = 9.0;
      let k16b: f64 = 16.0;
      let w: f64 = SinG(t * k90) * k16b;
      hand_r_x = cx + c46 + w;
      hand_r_y = c118;
      hand_l_y = c245 + breathe;
    } else if (a == 2) {
      crouch = c62v;
      head_drop = c18v;
      hand_l_x = cx - c58; hand_l_y = c268;
      hand_r_x = cx + c58; hand_r_y = c268;
    } else if (a == 3) {
      let k60: f64 = 6.0;
      let k30: f64 = 3.0;
      let s6: f64 = SinG(t * k60);
      let b: f64 = AbsG(s6);
      hip_y -= b * c14;
      hip_x += SinG(t * k30) * c14;
      lean = SinG(t * k30) * c8;
      hand_l_x = cx - c55; hand_l_y = c165 + s6 * c22;
      hand_r_x = cx + c55; hand_r_y = c165 - s6 * c22;
      foot_l_x = cx - c30 + s6 * c10;
      foot_r_x = cx + c30 - s6 * c10;
    } else if (a == 4) {
      let k18: f64 = 1.8;
      let k05: f64 = 0.5;
      let k: f64 = SinG(t * k18) * k05 + k05;
      lean = k * c62v;
      head_drop = k * c34;
      hip_y += k * c8;
      hand_l_x = cx - c40 - k * c18v; hand_l_y = c250 + k * c6v;
      hand_r_x = cx + c40 + k * c18v; hand_r_y = c250 + k * c6v;
    } else if (a == 5) {
      hand_r_x = cx + c34;
      hand_r_y = c168;
      hand_l_y = c248;
      hip_y = 235.0;
    } else {
      hand_l_y += breathe;
      hand_r_y += breathe;
    }
    hip_y += crouch;

    let neck_x: f64 = hip_x + lean * k055;
    let neck_y: f64 = hip_y - c62v + head_drop * k04 + crouch * k025;
    let head_x: f64 = hip_x + lean;
    let head_y: f64 = neck_y - c26 + head_drop * k06;

    self.target[0] = hip_x; self.target[1] = hip_y;
    self.target[2] = neck_x; self.target[3] = neck_y;
    self.target[4] = head_x; self.target[5] = head_y;
    self.target[6] = hand_l_x; self.target[7] = hand_l_y;
    self.target[8] = hand_r_x; self.target[9] = hand_r_y;
    self.target[10] = foot_l_x; self.target[11] = ground;
    self.target[12] = foot_r_x; self.target[13] = ground;
    self.target[14] = (neck_x + hand_l_x) / k2v - c10; self.target[15] = (neck_y + hand_l_y) / k2v + c8;
    self.target[16] = (neck_x + hand_r_x) / k2v + c10; self.target[17] = (neck_y + hand_r_y) / k2v + c8;
    self.target[18] = (hip_x + foot_l_x) / k2v - k2v; self.target[19] = (hip_y + ground) / k2v + crouch * k03;
    self.target[20] = (hip_x + foot_r_x) / k2v + k2v; self.target[21] = (hip_y + ground) / k2v + crouch * k03;
  }

  fn Step(ref self) {
    self.frame += 1;
    let sixty: f64 = 60.0;
    let t: f64 = I2F(self.frame) / sixty;
    self.Compute(t);
    let one: f64 = 1.0;
    let twelve: f64 = 12.0;
    if (self.blend < one) {
      self.blend += one / twelve;
      if (self.blend > one) { self.blend = one; }
      let b: f64 = self.blend;
      let k30: f64 = 3.0;
      let k20: f64 = 2.0;
      let e: f64 = b * b * (k30 - k20 * b);
      for (i: i32 in Core.Range(22)) {
        self.pose[i] = self.prev[i] + (self.target[i] - self.prev[i]) * e;
      }
    } else {
      for (i: i32 in Core.Range(22)) { self.pose[i] = self.target[i]; }
    }
  }

  fn Steps(ref self, n: i32) {
    for (i: i32 in Core.Range(n)) { self.Step(); }
  }

  fn Stream(ref self, n: i32) {
    for (i: i32 in Core.Range(n)) {
      self.Step();
      self.PrintPose("F");
    }
  }

  fn PrintPose(ref self, label: str) {
    PrintLabel(label);
    Core.PrintChar(':');
    let scale: f64 = 10000.0;
    for (i: i32 in Core.Range(22)) {
      if (i > 0) { Core.PrintChar(','); }
      Core.Print(ToI32(self.pose[i] * scale));
    }
    Core.PrintChar('\n');
  }

  var pose: array(f64, 22);
  var prev: array(f64, 22);
  var target: array(f64, 22);
  var action: i32;
  var frame: i32;
  var blend: f64;
}

fn Run() {
  var c: PoseCore = PoseCore.Make();
  c.Stream(60);
  c.SetAction(1); c.Stream(90);
  c.SetAction(2); c.Stream(75);
  c.SetAction(3); c.Stream(150);
  c.SetAction(4); c.Stream(90);
  c.SetAction(5); c.Stream(45);
  c.SetAction(1); c.Stream(60);
  c.SetAction(3); c.Stream(90);
  c.SetAction(0); c.Stream(60);
}
