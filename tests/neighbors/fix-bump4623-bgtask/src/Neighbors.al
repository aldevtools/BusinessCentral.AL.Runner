// A page background task's worker sets a filter in filter group 1 and reads; the test session inserts a row the filter keeps,
// without a commit, and the worker reads again. BC answers the first answer when the test session holds a group 1 entry of
// another table only (corpus BgTaskQueryCache.al:3391 with tests/al-language-xapp-a/G1sXaInstall.al:116-124). Neighbors:
// who set the other table's entry, an entry of the read's own table, no entry at all.
table 50100 "NB4623 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Group"; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Description; Text[50]) { }
    }
    keys { key(PK; "Group", "Line No.") { Clustered = true; } }
}

table 50101 "NB4623 Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50102 "NB4623 Rows"
{
    PageType = List;
    SourceTable = "NB4623 Row";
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

codeunit 50103 "NB4623 Reader"
{
    trigger OnRun()
    var
        Row: Record "NB4623 Row";
        Parameters: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Group: Text;
    begin
        Parameters := Page.GetBackgroundParameters();
        Parameters.Get('Group', Group);
        Row.FilterGroup(1);
        Row.SetRange("Group", Group);
        Row.FilterGroup(0);
        Results.Add('Seen', StrSubstNo('%1|%2', Row.Count(), Row.IsEmpty()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

codeunit 50120 "NB4623 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure NewGroup(): Code[20]
    begin
        exit(CopyStr(DelChr(Format(CreateGuid()), '=', '{}-'), 1, 20));
    end;

    local procedure Run(var Rows: TestPage "NB4623 Rows"; Group: Code[20]): Text
    var
        Parameters: Dictionary of [Text, Text];
        Results: Dictionary of [Text, Text];
        Seen: Text;
    begin
        Parameters.Add('Group', Group);
        Results := Rows.RunPageBackgroundTask(Codeunit::"NB4623 Reader", Parameters, false);
        Results.Get('Seen', Seen);
        exit(Seen);
    end;

    // The first read, an Insert without a commit and a read of the group, the second read: 'first / again'.
    local procedure FirstAndAgain(): Text
    var
        Rows: TestPage "NB4623 Rows";
        Row: Record "NB4623 Row";
        G: Code[20];
        Seen: Text;
    begin
        G := NewGroup();
        Rows.OpenView();
        Seen := Run(Rows, G);
        Row."Group" := G;
        Row."Line No." := 1;
        Row.Insert();
        Row.SetRange("Group", G);
        if Row.FindFirst() then;
        Seen += ' / ' + Run(Rows, G);
        Rows.Close();
        exit(Seen);
    end;

    [Test]
    procedure NoTestSessionEntry()
    begin
        Error(FirstAndAgain());
    end;

    [Test]
    procedure TestCodeEntryOfAnotherTable()
    var
        Other: Record "NB4623 Other";
    begin
        Other.FilterGroup(1);
        Other.SetFilter(Qty, '>=3');
        Other.FilterGroup(0);
        Error(FirstAndAgain());
    end;

    [Test]
    procedure TestCodeEntryOfTheReadTable()
    var
        Row: Record "NB4623 Row";
    begin
        Row.FilterGroup(1);
        Row.SetFilter("Line No.", '>=0');
        Row.FilterGroup(0);
        Error(FirstAndAgain());
    end;
}
