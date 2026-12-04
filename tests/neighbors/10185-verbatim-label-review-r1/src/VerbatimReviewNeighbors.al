// Review round 1 of PR 10196: neighbors the probe does not measure keep main's reading.
table 78130 "LT VL At Tab"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Pk; Integer) { Caption = 'a@''b'; }
    }

    keys
    {
        key(PK; Pk) { Clustered = true; }
    }
}

codeunit 78129 "LT VL Review Neighbors"
{
    Subtype = Test;

    // Not measured (only `@'Cloud'` is, must-not-compile 4010): no AL0112, read as main reads it.
    [Scope(@'OnPrem')]
    procedure ScopedOnPremVerbatim(): Integer
    begin
        exit(1);
    end;

    [Test]
    procedure ScopeOnPremVerbatimKeepsMain()
    begin
        if ScopedOnPremVerbatim() <> 1 then
            Error('expected 1');
    end;

    // A `@` inside a plain literal of a property is no verbatim literal.
    [Test]
    procedure AtSignInsidePlainCaption()
    var
        R: Record "LT VL At Tab";
    begin
        if R.FieldCaption(Pk) <> 'a@''b' then
            Error('expected [a@''b] but got [%1]', R.FieldCaption(Pk));
    end;
}

