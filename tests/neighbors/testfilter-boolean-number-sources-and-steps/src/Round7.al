// Round 7 (review of PR 10503 at b45eaff067, HIGH 1 to 3): a filter a writer outside the cells put on Rec, also one that writes
// the filter it found, keeps main's text. Every row is an observation: main and the head must answer alike. The handed record
// filters Flag = true; a table with a validate trigger, a subscriber of OnAfterValidateEvent and a subscriber of
// OnBeforeModifyEvent each write the same filter (cells `Same`) or the other value (cells `Other`) on Rec.
table 50862 "TFR Val Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
        field(3; TagSame; Code[10])
        {
            trigger OnValidate()
            begin
                Rec.SetRange(Flag, true);
            end;
        }
        field(4; TagOther; Code[10])
        {
            trigger OnValidate()
            begin
                Rec.SetRange(Flag, false);
            end;
        }
        field(5; Note; Code[10]) { }
        field(6; Mark; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50863 "TFR Val Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"TFR Val Row", 'OnAfterValidateEvent', 'Note', false, false)]
    local procedure AfterNote(var Rec: Record "TFR Val Row")
    begin
        if Rec.Note = 'SAME' then
            Rec.SetRange(Flag, true);
        if Rec.Note = 'OTHER' then
            Rec.SetRange(Flag, false);
    end;

    [EventSubscriber(ObjectType::Table, Database::"TFR Val Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "TFR Val Row"; var xRec: Record "TFR Val Row"; RunTrigger: Boolean)
    begin
        if Rec.Mark = 'SAME' then
            Rec.SetRange(Flag, true);
        if Rec.Mark = 'OTHER' then
            Rec.SetRange(Flag, false);
    end;
}

page 50864 "TFR Val List"
{
    PageType = List;
    SourceTable = "TFR Val Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(TagSameCtl; Rec.TagSame) { }
                field(TagOtherCtl; Rec.TagOther) { }
                field(NoteCtl; Rec.Note) { }
                field(MarkCtl; Rec.Mark) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoOp)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50865 "TFR OnInit List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
            }
        }
    }

    trigger OnInit()
    begin
        Rec.SetRange(Flag, true);
    end;
}

page 50868 "TFR CopyFilter List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id)
                {
                    trigger OnDrillDown()
                    var
                        Other: Record "TFR Row";
                    begin
                        Other.SetRange(Flag, true);
                        Other.CopyFilter(Flag, Rec.Flag);
                    end;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoOp)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50869 "TFR SetRecFilter List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id)
                {
                    trigger OnDrillDown()
                    begin
                        Rec.SetRecFilter();
                    end;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoOp)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50870 "TFR RecordRef List"
{
    PageType = List;
    SourceTable = "TFR Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id)
                {
                    trigger OnDrillDown()
                    var
                        RecRef: RecordRef;
                        FldRef: FieldRef;
                    begin
                        RecRef.GetTable(Rec);
                        FldRef := RecRef.Field(2);
                        FldRef.SetRange(true);
                        RecRef.SetTable(Rec);
                    end;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoOp)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

codeunit 50871 "TFR Round7 Writer Tests"
{
    Subtype = Test;

    local procedure SeedRows()
    var
        R: Record "TFR Row";
    begin
        R.DeleteAll();
        R.Id := 1; R.Flag := false; R.Insert();
        R.Id := 2; R.Flag := true; R.Insert();
        R.Id := 3; R.Flag := false; R.Insert();
        R.Id := 4; R.Flag := true; R.Insert();
    end;

    local procedure ValDrive(FieldName: Text; Value: Text): Text
    var
        V: Record "TFR Val Row";
        P: TestPage "TFR Val List";
    begin
        V.DeleteAll();
        V.Id := 1; V.Flag := true; V.Insert();
        V.Id := 2; V.Flag := true; V.Insert();
        V.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR Val List", V);
        P.First();
        case FieldName of
            'TagSame':
                P.TagSameCtl.SetValue(Value);
            'TagOther':
                P.TagOtherCtl.SetValue(Value);
            'Note':
                P.NoteCtl.SetValue(Value);
            'Mark':
                P.MarkCtl.SetValue(Value);
        end;
        P.NoOp.Invoke();
        exit(P.Filter.GetFilter(Flag));
    end;

    // H1: a validate trigger of the table writes the filter it found, or the other value; a no-op action follows.
    [Test]
    procedure TableOnValidate_SameFilter_ThenNoOpAction()
    begin
        Error('OBS %1', ValDrive('TagSame', 'X'));
    end;

    [Test]
    procedure TableOnValidate_OtherFilter_ThenNoOpAction()
    begin
        Error('OBS %1', ValDrive('TagOther', 'X'));
    end;

    // H1: a subscriber of OnAfterValidateEvent.
    [Test]
    procedure AfterValidateSubscriber_SameFilter_ThenNoOpAction()
    begin
        Error('OBS %1', ValDrive('Note', 'SAME'));
    end;

    [Test]
    procedure AfterValidateSubscriber_OtherFilter_ThenNoOpAction()
    begin
        Error('OBS %1', ValDrive('Note', 'OTHER'));
    end;

    // H1: a subscriber of OnBeforeModifyEvent.
    [Test]
    procedure BeforeModifySubscriber_SameFilter_ThenNoOpAction()
    begin
        Error('OBS %1', ValDrive('Mark', 'SAME'));
    end;

    [Test]
    procedure BeforeModifySubscriber_OtherFilter_ThenNoOpAction()
    begin
        Error('OBS %1', ValDrive('Mark', 'OTHER'));
    end;

    // H2: OnInit of the page writes the filter before the open's end (a page extension has no OnInit trigger: AL0162).
    [Test]
    procedure PageOnInit_WritesFilter_OpenView()
    var
        P: TestPage "TFR OnInit List";
    begin
        SeedRows();
        P.OpenView();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure PageOnInit_WritesFilter_HandedRecord()
    var
        R: Record "TFR Row";
        P: TestPage "TFR OnInit List";
    begin
        SeedRows();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR OnInit List", R);
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    // H3: identical rewrites of Rec's filter through CopyFilter into Rec, SetRecFilter and a RecordRef round trip.
    [Test]
    procedure CopyFilterIntoRec_Identical_ThenNoOpAction()
    var
        R: Record "TFR Row";
        P: TestPage "TFR CopyFilter List";
    begin
        SeedRows();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR CopyFilter List", R);
        P.IdCtl.Drilldown();
        P.NoOp.Invoke();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure SetRecFilter_ThenNoOpAction()
    var
        R: Record "TFR Row";
        P: TestPage "TFR SetRecFilter List";
    begin
        SeedRows();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR SetRecFilter List", R);
        P.IdCtl.Drilldown();
        P.NoOp.Invoke();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;

    [Test]
    procedure RecordRefRoundTrip_Identical_ThenNoOpAction()
    var
        R: Record "TFR Row";
        P: TestPage "TFR RecordRef List";
    begin
        SeedRows();
        R.SetRange(Flag, true);
        P.Trap();
        Page.Run(Page::"TFR RecordRef List", R);
        P.IdCtl.Drilldown();
        P.NoOp.Invoke();
        Error('OBS %1', P.Filter.GetFilter(Flag));
    end;
}
