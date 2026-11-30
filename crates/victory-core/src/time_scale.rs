//! `VICTORY_TIME_SCALE`: slow the title's perception of time so that its
//! simulation runs at the host's actual render rate instead of skipping
//! ahead.
//!
//! Two modes:
//!
//! - A number, `0.2` for instance: time passes at that fraction of the
//!   host's. A fixed fraction only matches one render rate, though. The
//!   title steps its simulation at 30 Hz of its own time, so a scale of
//!   `f` asks for `30f` steps a second while the host delivers `R` frames
//!   a second; the two agree only where `f = R/30`. At five frames a
//!   second that is 0.17, near the 0.2 that worked; at a fifth of a frame
//!   a second it is 0.007, thirty times smaller. One number cannot cover
//!   a rate that swings that far.
//!
//! - `frame`: time advances by one simulation step for every frame the
//!   host presents, and not at all between frames. The title's clock stops
//!   being the wall's and becomes the renderer's, so a scene plays at the
//!   pace the pictures arrive however long each takes. Nothing streams in
//!   and back out while the renderer is still a second behind.
//!
//! Unset leaves time alone. The frame mode needs [`set_step`] from
//! whoever knows the counter's frequency, and [`presented`] from whoever
//! presents; without the first it falls back to leaving time alone.

use std::sync::atomic::{AtomicU64, Ordering::Relaxed};

/// How the title's clock is driven.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Mode {
    /// Not at all.
    Real,
    /// A fixed fraction of the host's time.
    Fixed,
    /// One simulation step per presented frame.
    Frame,
}

fn mode() -> Mode {
    static MODE: std::sync::OnceLock<Mode> = std::sync::OnceLock::new();
    *MODE.get_or_init(|| match std::env::var("VICTORY_TIME_SCALE") {
        Ok(v) if v.trim().eq_ignore_ascii_case("frame") => Mode::Frame,
        Ok(v) => match v.trim().parse::<f64>() {
            Ok(f) if f > 0.0 && f <= 1.0 => Mode::Fixed,
            _ => Mode::Real,
        },
        Err(_) => Mode::Real,
    })
}

/// The scale factor from `VICTORY_TIME_SCALE`, or 0.0 when time is not
/// scaled by a fixed fraction.
pub fn factor() -> f64 {
    static FACTOR: std::sync::OnceLock<f64> = std::sync::OnceLock::new();
    *FACTOR.get_or_init(|| {
        std::env::var("VICTORY_TIME_SCALE")
            .ok()
            .and_then(|v| v.trim().parse::<f64>().ok())
            .filter(|&f| f > 0.0 && f <= 1.0)
            .unwrap_or(0.0)
    })
}

/// Counter ticks one presented frame stands for, and milliseconds; both
/// zero until [`set_step`] is called.
static STEP_QPC: AtomicU64 = AtomicU64::new(0);
static STEP_MS: AtomicU64 = AtomicU64::new(0);

/// Frames the host has presented.
static FRAMES: AtomicU64 = AtomicU64::new(0);

/// `frequency` is the performance counter's ticks per second; `hz` the
/// rate the title steps its simulation at (30 for this title). Called by
/// whoever can ask the host for the frequency, since this crate is of no
/// particular platform.
pub fn set_step(frequency: u64, hz: u64) {
    let hz = hz.max(1);
    STEP_QPC.store(frequency / hz, Relaxed);
    STEP_MS.store((1000 / hz).max(1), Relaxed);
}

/// The host presented a frame. In `frame` mode this is what moves the
/// title's clock; in the others it is only counted.
pub fn presented() {
    FRAMES.fetch_add(1, Relaxed);
}

/// Frames presented so far.
pub fn frames() -> u64 {
    FRAMES.load(Relaxed)
}

/// Whether the clock follows presented frames, which needs both the mode
/// and a step to have been set.
fn by_frame() -> bool {
    mode() == Mode::Frame && STEP_QPC.load(Relaxed) != 0
}

static BASE_REAL: AtomicU64 = AtomicU64::new(0);

/// The title's counter reading for a host reading of `real`.
pub fn scale_qpc(real: u64) -> u64 {
    if mode() == Mode::Real {
        return real;
    }
    let base = BASE_REAL.load(Relaxed);
    if base == 0 {
        BASE_REAL.compare_exchange(0, real, Relaxed, Relaxed).ok();
        return real;
    }
    if by_frame() {
        // Nothing between frames: the title sees the same instant until
        // the next picture is on the screen.
        return base.wrapping_add(FRAMES.load(Relaxed).wrapping_mul(STEP_QPC.load(Relaxed)));
    }
    let f = factor();
    if f == 0.0 {
        return real;
    }
    base + (real.saturating_sub(base) as f64 * f) as u64
}

/// The same for the 64-bit millisecond tick count, which does not wrap.
pub fn scale_tick64(real: u64) -> u64 {
    if mode() == Mode::Real {
        return real;
    }
    static BASE: AtomicU64 = AtomicU64::new(0);
    let base = BASE.load(Relaxed);
    if base == 0 {
        BASE.compare_exchange(0, real, Relaxed, Relaxed).ok();
        return real;
    }
    if by_frame() {
        return base.saturating_add(FRAMES.load(Relaxed).saturating_mul(STEP_MS.load(Relaxed)));
    }
    let f = factor();
    if f == 0.0 {
        return real;
    }
    base.saturating_add((real.saturating_sub(base) as f64 * f) as u64)
}

/// The same for a millisecond tick count.
pub fn scale_tick(real: u32) -> u32 {
    if mode() == Mode::Real {
        return real;
    }
    static TICK_BASE: AtomicU64 = AtomicU64::new(0);
    let real64 = u64::from(real);
    let base = TICK_BASE.load(Relaxed);
    if base == 0 {
        TICK_BASE.compare_exchange(0, real64, Relaxed, Relaxed).ok();
        return real;
    }
    if by_frame() {
        let step = STEP_MS.load(Relaxed);
        return base.wrapping_add(FRAMES.load(Relaxed).wrapping_mul(step)) as u32;
    }
    let f = factor();
    if f == 0.0 {
        return real;
    }
    base.wrapping_add((real64.wrapping_sub(base) as f64 * f) as u64) as u32
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_step_is_the_frequency_over_the_rate() {
        set_step(10_000_000, 30);
        assert_eq!(STEP_QPC.load(Relaxed), 333_333);
        assert_eq!(STEP_MS.load(Relaxed), 33);
    }

    #[test]
    fn a_rate_of_zero_does_not_divide_by_it() {
        set_step(10_000_000, 0);
        assert_eq!(STEP_QPC.load(Relaxed), 10_000_000);
        assert_eq!(STEP_MS.load(Relaxed), 1000);
    }
}
