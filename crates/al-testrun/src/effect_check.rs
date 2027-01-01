//! The differential mode of the effect log (ADR-087 step 1): with `AL_EFFECT_LOG_CHECK=1` every test body runs inside a
//! window of the log (al-vm `effect_log.rs`), and one line on stderr says, per body, how many entries the window held,
//! whether the log knows it is complete, and each class whose entries differ from the counter the session keeps today
//! (`DIFFERS`: a dispatch point is missing). Off, a test body pays one read of a flag. It changes no outcome.

use al_builtins::native::Signal;
use al_vm::Session;

fn on() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("AL_EFFECT_LOG_CHECK").is_some())
}

/// Runs `body`, a test method's body, inside a differential check when the mode is on.
pub(crate) fn checked<V>(
    session: &mut Session,
    body: impl FnOnce(&mut Session) -> Result<V, Signal>,
) -> Result<V, Signal> {
    if !on() {
        return body(session);
    }
    let check = session.effect_check_begin();
    let out = body(session);
    let c = session.effect_check_end(check);
    let differs = if c.differs.is_empty() {
        String::new()
    } else {
        format!(" DIFFERS {}", c.differs.join("; "))
    };
    eprintln!(
        "effect-log: entries={} window={}{differs}",
        c.entries,
        c.unknown.unwrap_or("known")
    );
    out
}
