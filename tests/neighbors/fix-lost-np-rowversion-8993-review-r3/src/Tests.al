// Review round 3 of al-runner PR 9787 (issue 8993). Stored rows and buffers keep main's numbering; the value a send gives a
// row (assumption restamped-row-version-at-send, corpus PR 1740, merged, not pinned) shows only where AL code reads a row version. Each
// test is one reader or one shape next to the measured cells: queries on a table whose row a send moved, the refusal after
// a shown value main refused, a page that rereads its row after a Get, a copy after the send, a filter on a row a Modify
// moved, Format, FieldRef, TransferFields and a FlowField over SystemRowVersion.

table 89990 "R3 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 89991 "R3 Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; MaxVersion; BigInteger)
        {
            FieldClass = FlowField;
            CalcFormula = max("R3 Other".SystemRowVersion);
        }
        field(4; LookupVersion; BigInteger)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("R3 Other".SystemRowVersion where(Id = field(Id)));
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

query 89992 "R3 Row Versions"
{
    elements
    {
        dataitem(Row; "R3 Row")
        {
            column(Id; Id) { }
            column(RowVersion; SystemRowVersion) { }
        }
    }
}

query 89993 "R3 Other Versions"
{
    elements
    {
        dataitem(Other; "R3 Other")
        {
            column(Id; Id) { }
            column(RowVersion; SystemRowVersion) { }
        }
    }
}

query 90000 "R3 Other Ids"
{
    elements
    {
        dataitem(Other; "R3 Other")
        {
            column(Id; Id) { }
        }
    }
}

codeunit 89994 "R3 Log"
{
    SingleInstance = true;

    var
        Reads: Integer;

    procedure Read()
    begin
        Reads += 1;
    end;

    procedure Count(): Integer
    begin
        exit(Reads);
    end;
}

page 89995 "R3 Rows"
{
    PageType = List;
    SourceTable = "R3 Row";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(IdCtl; Rec.Id) { }
                field(NameCtl; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OpenTarget)
            {
                RunObject = page "R3 Target";
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "R3 Log";
    begin
        Log.Read();
    end;
}

page 89996 "R3 Target"
{
    PageType = Card;
    SourceTable = "R3 Other";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { }
        }
    }
}

codeunit 89997 Tests
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Commit();
    end;

    // R3 Row inserted first, R3 Other second; the Get of R3 Other sends its row first. Returns the value the Get shows.
    local procedure OtherSentFirst(): BigInteger
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        exit(Other.SystemRowVersion);
    end;

    // A committed R3 Other row modified while R3 Row holds an unsent row. Returns the value a Get shows.
    local procedure ModifiedWhileUnsent(): BigInteger
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        Clean();
        Other.Id := 1;
        Other.Insert();
        Commit();
        Row.Id := 1;
        Row.Insert();
        Other.Name := 'x';
        Other.Modify();
        Other.Get(1);
        exit(Other.SystemRowVersion);
    end;

    [Test]
    procedure QueryOtherSentFirst()
    var
        Q: Query "R3 Other Versions";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Q.SetFilter(RowVersion, '%1', V);
        Q.Open();
        if not Q.Read() then
            Error('no row');
        if Q.RowVersion <> V then
            Error('query differs from the record');
    end;

    // A query on the moved rows that reads no row version: main's answer, no assumption.
    [Test]
    procedure QueryWithoutRowVersion()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
        Q: Query "R3 Other Ids";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        Q.Open();
        if not Q.Read() then
            Error('no row');
    end;

    [Test]
    procedure QueryModifiedWhileUnsent()
    var
        Q: Query "R3 Other Versions";
        V: BigInteger;
    begin
        V := ModifiedWhileUnsent();
        Q.Open();
        if not Q.Read() then
            Error('no row');
        if Q.RowVersion <> V then
            Error('query differs from the record');
    end;

    [Test]
    procedure CopyReadAfterShownOtherRow()
    var
        Row: Record "R3 Row";
        Copy: Record "R3 Row";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Row.Id := 2;
        Row.Insert();
        Copy := Row;
        if Copy.SystemRowVersion <= V then
            Error('not above other');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure PageRereadAfterGet()
    var
        Row: Record "R3 Row";
        Log: Codeunit "R3 Log";
        P: TestPage "R3 Rows";
        Before: Integer;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        P.OpenView();
        P.GoToKey(2);
        Before := Log.Count();
        P.OpenTarget.Invoke();
        if Log.Count() <> Before then
            Error('the page read its row again');
        P.Close();
    end;

    [PageHandler]
    procedure TargetHandler(var P: TestPage "R3 Target")
    begin
    end;

    [Test]
    procedure CopyAfterSend()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
        Copy: Record "R3 Row";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Row.Id := 2;
        Row.Insert();
        Commit();
        Copy := Row;
        Other.Get(1);
        if Copy.SystemRowVersion >= Other.SystemRowVersion then
            Error('copy not below other');
    end;

    [Test]
    procedure FilterOnModifiedRow()
    var
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        V := ModifiedWhileUnsent();
        Other.SetFilter(SystemRowVersion, '%1', V);
        if Other.IsEmpty() then
            Error('filter misses the row');
    end;

    [Test]
    procedure FormatOfSentValue()
    var
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Other.Get(1);
        if Format(Other.SystemRowVersion) <> Format(V) then
            Error('format differs from the read');
    end;

    [Test]
    procedure FieldRefOfSentValue()
    var
        Other: Record "R3 Other";
        RecRef: RecordRef;
        FRef: FieldRef;
        V: BigInteger;
    begin
        V := OtherSentFirst();
        RecRef.Open(Database::"R3 Other");
        RecRef.FindFirst();
        FRef := RecRef.Field(Other.FieldNo(SystemRowVersion));
        if Format(FRef.Value) <> Format(V) then
            Error('field ref differs from the read');
    end;

    [Test]
    procedure VariantOfSentValue()
    var
        Other: Record "R3 Other";
        X: Variant;
        V: BigInteger;
        W: BigInteger;
    begin
        V := OtherSentFirst();
        Other.Get(1);
        X := Other.SystemRowVersion;
        W := X;
        if W <> V then
            Error('variant differs from the read');
    end;

    [Test]
    procedure TransferFieldsSameTable()
    var
        Other: Record "R3 Other";
        Target: Record "R3 Other";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Other.Get(1);
        Target.TransferFields(Other);
        if Target.SystemRowVersion <> V then
            Error('transferred value differs from the read');
    end;

    [Test]
    procedure FlowFieldMaxOfSentValue()
    var
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Other.Get(1);
        Other.CalcFields(MaxVersion);
        if Other.MaxVersion <> V then
            Error('max differs from the read');
    end;

    [Test]
    procedure FlowFieldMaxOfModifiedRow()
    var
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        V := ModifiedWhileUnsent();
        Other.Get(1);
        Other.CalcFields(MaxVersion);
        if Other.MaxVersion <> V then
            Error('max differs from the read');
    end;

    [Test]
    procedure FlowFieldLookupOfSentValue()
    var
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Other.Get(1);
        Other.CalcFields(LookupVersion);
        if Other.LookupVersion <> V then
            Error('lookup differs from the read');
    end;

    [Test]
    procedure CalcSumsOfTwoSentValues()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Id := 2;
        Other.Insert();
        Other.Get(1);
        V := Other.SystemRowVersion;
        Other.Get(2);
        V += Other.SystemRowVersion;
        Other.CalcSums(SystemRowVersion);
        if Other.SystemRowVersion <> V then
            Error('sum differs from the read');
    end;
    // CalcFields is the first read of R3 Other after the Inserts: it takes main's numbering, so the Get after it agrees.
    [Test]
    procedure CalcFieldsFirstThenGet()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.CalcFields(MaxVersion);
        Other.Get(1);
        if Other.MaxVersion <> Other.SystemRowVersion then
            Error('max differs from the read');
    end;

    [Test]
    procedure CalcSumsFirstThenGet()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
        V: BigInteger;
    begin
        Clean();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.CalcSums(SystemRowVersion);
        V := Other.SystemRowVersion;
        Other.Get(1);
        if Other.SystemRowVersion <> V then
            Error('sum differs from the read');
    end;
}

// Own codeunit: main and head refuse this query, and a refusal skips the later tests of its codeunit.
codeunit 89998 TQuery
{
    Subtype = Test;
    TestPermissions = Disabled;

    // R3 Row inserted first, R3 Other second; the Get of R3 Other sends its row first. Returns the value the Get shows.
    local procedure OtherSentFirst(): BigInteger
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        DeleteAllRows();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        exit(Other.SystemRowVersion);
    end;

    local procedure DeleteAllRows()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Commit();
    end;

    [Test]
    procedure QueryColumnRowSentAfterOther()
    var
        Q: Query "R3 Row Versions";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Q.Open();
        Q.Read();
        if Q.RowVersion <= V then
            Error('row not above other');
    end;
}

// Own codeunit: main and head refuse this read.
codeunit 89999 TRefuse
{
    Subtype = Test;
    TestPermissions = Disabled;

    // R3 Row inserted first, R3 Other second; the Get of R3 Other sends its row first. Returns the value the Get shows.
    local procedure OtherSentFirst(): BigInteger
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        DeleteAllRows();
        Row.Id := 1;
        Row.Insert();
        Other.Id := 1;
        Other.Insert();
        Other.Get(1);
        exit(Other.SystemRowVersion);
    end;

    local procedure DeleteAllRows()
    var
        Row: Record "R3 Row";
        Other: Record "R3 Other";
    begin
        Row.DeleteAll();
        Other.DeleteAll();
        Commit();
    end;

    [Test]
    procedure CopyReadAfterShownRestampedRow()
    var
        Row: Record "R3 Row";
        Copy: Record "R3 Row";
        V: BigInteger;
    begin
        V := OtherSentFirst();
        Row.Get(1);
        V := Row.SystemRowVersion;
        Row.Id := 2;
        Row.Insert();
        Copy := Row;
        V := Copy.SystemRowVersion;
    end;
}
