// UI-independent commands, playback policy, and window placement.
#[derive(Debug, PartialEq)]
pub enum Command {
    Toggle,
    Mute,
    Seek(f64),
    Volume(f64),
    Float,
    Fullscreen,
    Leave,
}

pub fn shortcut(key: u16, shift: bool) -> Option<Command> {
    use Command::*;
    let step = if shift { 30.0 } else { 5.0 };
    Some(match key {
        0x20 | 107 => Toggle,
        109 => Mute,
        112 => Float,
        102 => Fullscreen,
        27 => Leave,
        0xf702 => Seek(-step),
        0xf703 => Seek(step),
        0xf700 => Volume(0.05),
        0xf701 => Volume(-0.05),
        _ => return None,
    })
}

pub fn seek(now: f64, duration: f64, delta: f64) -> Option<f64> {
    (duration.is_finite() && duration > 0.0 && now.is_finite())
        .then(|| (now + delta).clamp(0.0, duration))
}

#[derive(Clone, Copy, Debug, PartialEq)]
#[repr(C)]
pub struct Rect {
    pub x: f64,
    pub y: f64,
    pub w: f64,
    pub h: f64,
}

impl Rect {
    // AppKit uses a bottom-left origin, including negative coordinates on
    // secondary displays. Keep the top edge stable when changing presets.
    pub fn floating(self, previous: Rect, step: i32, youtube: bool, video_aspect: f64) -> Rect {
        let aspect = if (0.25..=4.0).contains(&video_aspect) {
            video_aspect
        } else {
            16.0 / 9.0
        };
        let min_width: f64 = if youtube { 360.0 } else { 260.0 };
        let first = previous.w < 1.0;
        let requested = if first {
            420.0
        } else {
            previous.w + 96.0 * step as f64
        };
        let w = requested.max(min_width).min(self.w);
        // Keep custom controls outside the YouTube embed. Native video
        // takes the whole window, with controls appearing on hover.
        let inset = if youtube { 42.0 } else { 0.0 };
        let h = if step == 0 && !first {
            previous.h
        } else {
            (w / aspect + 0.5) as u32 as f64 + inset
        };
        let h = h.max(if youtube { 242.0 } else { 146.0 }).min(self.h);
        let right = self.x + self.w - w;
        let top = self.y + self.h - h;
        let x = if first { right - 18.0 } else { previous.x };
        let y = if first {
            self.y + 18.0
        } else {
            previous.y + previous.h - h
        };
        Rect {
            x: x.clamp(self.x, right),
            y: y.clamp(self.y, top),
            w,
            h,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn transport_limits() {
        assert_eq!(seek(10., 12., 5.), Some(12.));
        assert_eq!(seek(1., 12., -5.), Some(0.));
        assert_eq!(seek(1., f64::INFINITY, 5.), None);
        assert_eq!(shortcut(0xf702, true), Some(Command::Seek(-30.)));
    }
    #[test]
    fn floating_sizes_stay_on_display() {
        let display = Rect {
            x: -1280.,
            y: 50.,
            w: 1280.,
            h: 720.,
        };
        let empty = Rect {
            x: 0.,
            y: 0.,
            w: 0.,
            h: 0.,
        };
        let mut r = display.floating(empty, 0, false, 0.);
        assert_eq!(r.h, 236.);
        assert_eq!(display.floating(empty, 0, true, 0.).h, 278.);
        assert_eq!((r.x, r.y), (-438., 68.));
        assert_eq!(display.floating(r, 0, false, 1.), r);
        for step in [1, 1, -1, -1, -1, -1] {
            r = display.floating(r, step, true, 16. / 9.);
            assert!(r.x >= display.x && r.x + r.w <= 0. && r.y >= 50. && r.y + r.h <= 770.);
            assert!(r.w >= 360. && r.h >= 242.);
        }
    }
}
