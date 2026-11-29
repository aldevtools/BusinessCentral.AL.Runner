// Neighbors of the query cache's group 1 rule (al-vm group1_sessions.rs `enter_worker`): a worker's read with its own
// filter in filter group 1 is cached when the test session holds exactly the group 1 entries its login left, as
// BgTaskQueryCache.al:3391 ran with the corpus's OnAfterLogin subscriber (G1sXaInstall.al:116-124). This app's own
// OnAfterLogin subscriber sets the same kind of entry. Each test reads an empty group in the worker, inserts a line the
// filters keep, and reads again: '-|-|0|Yes' is the first answer kept, 'a|a|1|No' the rows read as they are.
table 99570 "NB G1L Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Group"; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Description; Text[50]) { }
    }
    keys
    {
        key(PK; "Group", "Line No.") { Clustered = true; }
    }
}

table 99571 "NB G1L Login Item"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Qty; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 99572 "NB G1L Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 99570 "NB G1L Rows"
{
    PageType = List;
    SourceTable = "NB G1L Row";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Group"; Rec."Group") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}

codeunit 99570 "NB G1L Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Item: Record "NB G1L Login Item";
    begin
        Item.FilterGroup(1);
        Item.SetFilter(Qty, '>=3');
        Item.FilterGroup(0);
    end;
}

codeunit 99571 "NB G1L Reader"
{
    trigger OnRun()
    var
        Row: Record "NB G1L Row";
        Parameters: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Group: Text;
        First: Text;
        Last: Text;
    begin
        Parameters := Page.GetBackgroundParameters();
        Parameters.Get('Group', Group);
        Row.FilterGroup(1);
        Row.SetRange("Group", Group);
        Row.FilterGroup(0);
        First := '-';
        Last := '-';
        if Row.FindFirst() then
            First := Row.Description;
        if Row.FindLast() then
            Last := Row.Description;
        Results.Add('Seen', First + '|' + Last + '|' + Format(Row.Count()) + '|' + Format(Row.IsEmpty()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

codeunit 99572 "NB G1L Tests"
{
    Subtype = Test;

    local procedure Run(var Rows: TestPage "NB G1L Rows"; Group: Code[20]): Text
    var
        Parameters: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Seen: Text;
    begin
        Parameters.Add('Group', Group);
        Results := Rows.RunPageBackgroundTask(Codeunit::"NB G1L Reader", Parameters, false);
        Results.Get('Seen', Seen);
        exit(Seen);
    end;

    local procedure InsertAfterFirstRead(Group: Code[20]): Text
    var
        Rows: TestPage "NB G1L Rows";
        Row: Record "NB G1L Row";
        Seen: Text;
    begin
        Rows.OpenView();
        if Run(Rows, Group) <> '-|-|0|Yes' then
            Error('first reads: not empty');
        Row."Group" := Group;
        Row."Line No." := 1;
        Row.Description := 'a';
        Row.Insert();
        Seen := Run(Rows, Group);
        Rows.Close();
        exit(Seen);
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    // The pin's shape: the test session holds only its login's entry. Main read the rows as they are.
    [Test]
    procedure LoginEntryOnly_FirstAnswerKept()
    begin
        Expect('-|-|0|Yes', InsertAfterFirstRead('G1'));
    end;

    // The test session set its own group 1 filter on another table first: not measured, main's reads.
    [Test]
    procedure OwnEntryOnOtherTable_MainReads()
    var
        Other: Record "NB G1L Other";
    begin
        Other.FilterGroup(1);
        Other.SetRange(Id, 1);
        Other.FilterGroup(0);
        Expect('a|a|1|No', InsertAfterFirstRead('G2'));
    end;

    // The test session changed the login's entry: not measured, main's reads.
    [Test]
    procedure LoginEntryChanged_MainReads()
    var
        Item: Record "NB G1L Login Item";
    begin
        Item.FilterGroup(1);
        Item.SetFilter(Qty, '>=5');
        Item.FilterGroup(0);
        Expect('a|a|1|No', InsertAfterFirstRead('G3'));
    end;

    // The test session set its own group 1 filter on the worker's table: the worker runs without it (kept aside); main's reads.
    [Test]
    procedure OwnEntryOnWorkerTable_MainReads()
    var
        Row: Record "NB G1L Row";
    begin
        Row.FilterGroup(1);
        Row.SetRange("Group", 'G4');
        Row.FilterGroup(0);
        Expect('a|a|1|No', InsertAfterFirstRead('G4'));
    end;
}
