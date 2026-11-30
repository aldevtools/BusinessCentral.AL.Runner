SESSION_INSTALL_EVENTS_STOP_LEFT => {
    key: "session.install-events-stop-left",
    probe: Issue {
        repo: Runner,
        number: 9659,
        what: "Company Triggers subscribers that stopped in a partner dependency app's install session left session state the runner does not set back (the Random sequence); main never ran them, and what BC keeps when such a subscriber fails is not measured",
    },
}
