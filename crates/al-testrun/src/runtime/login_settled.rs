//! What the login of a partner dependency app left that does not depend on how many logins ran (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`). BC logs in once per company at each publish of an app and once in the test
//! session, so several logins ran before the first test, and how many depends on the tool. The runner's own login is one of
//! them: here it runs twice more, each time in a session of its own on the data the one before left. What those two leave
//! alike is what every later login leaves. Not seen: a value that changes only after more logins than that.
//!
//! Entry point: [`settle`].

use crate::install::NotOpened;
use al_sema::lower::Lowered;
use al_vm::{Baseline, COUNTS_LOGINS, Session};

/// Runs the login twice more with `once_more` (a new session on the data given, after its login; `None`: the login did not
/// end) and settles `session`, whose login just ran: its isolated storage (al-vm `Session::settle_login_storage`), and the
/// SingleInstance codeunits, whose reads are refused where one of the two logins left other globals than the session's.
/// `Err`, main's answer for such a codeunit: a login did not end a second time.
pub(super) fn settle(
    lowered: &Lowered,
    session: &mut Session,
    once_more: impl Fn(&Baseline) -> Option<Session>,
) -> Result<(), NotOpened> {
    let again = |on: &mut Session| once_more(&on.capture_baseline());
    let Some((mut then, mut last)) = again(session).and_then(|mut then| again(&mut then).map(|last| (then, last)))
    else {
        return Err(NotOpened::from(
            "OnAfterLogin raised to the login subscribers of the partner dependency apps ran before the first test and changed isolated storage, which this test codeunit can read and which is not a row the run can watch: what BC leaves there is not pinned".to_string(),
        ));
    };
    let (first, second, third) = (session.left_stamp(), then.left_stamp(), last.left_stamp());
    let mut differ = first.changed(&third).singles;
    differ.extend(second.changed(&third).singles);
    for object in differ.into_keys() {
        let name = &lowered.program.objects[object].name;
        let why = format!("a read of a global of SingleInstance codeunit {name} {COUNTS_LOGINS}");
        if !session.mark_single_unmeasured(object, why.clone().into()) {
            return Err(NotOpened::from(format!(
                "a later login made its instance, the test session's did not: {why}"
            )));
        }
    }
    session.settle_login_storage(&then, &last);
    Ok(())
}
