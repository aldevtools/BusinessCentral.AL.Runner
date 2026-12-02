// The setup ask before the login with NP Retail's cache shape (al-runner issue 9977): the wrapper cache of cell W1 keeps what
// the ask and the login left; a cache whose ask changes two Booleans is refused after the ask; a test that reads nothing.
codeunit 72350 "NBPW Tests"
{
    Subtype = Test;

    [Test]
    procedure WrapperCacheAsW1()
    var
        C: Codeunit "NBPW Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    [Test]
    procedure TwoBooleansInTheAsk()
    var
        C: Codeunit "NBPW Two Cache";
    begin
        if C.State() <> 'Yes,Yes,Yes;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;
}

// Its own test codeunit: the runner refuses to write the rows of a test whose global it cannot read, and that must
// not stop the tests above (9977).
codeunit 72351 "NBPW Reads Nothing Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
