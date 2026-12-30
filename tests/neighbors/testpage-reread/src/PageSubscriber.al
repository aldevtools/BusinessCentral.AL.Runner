// The page's own OnModifyRecordEvent subscriber at the save before another page's action: one that passes (cells
// D_Card_Subscriber) and one that raises (no cell: main's answer).
codeunit 86670 "RS Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Raising: Boolean;

    procedure Arm(Raise: Boolean)
    begin
        Entries := '';
        Raising := Raise;
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ' ';
    end;

    procedure Raises(): Boolean
    begin
        exit(Raising);
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    procedure Stored(): Text
    var
        Row: Record "RS Row";
    begin
        Row.Get(1);
        exit(Row.Description);
    end;
}
table 86670 "RS Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Description; Text[30]) { }
    }
    keys { key(PK; "Line No.") { } }
}
page 86670 "RS Card"
{
    PageType = Card;
    SourceTable = "RS Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { field(Description; Rec.Description) { } } }
}
page 86671 "RS Other"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    actions
    {
        area(Processing)
        {
            action(Ping)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    Log: Codeunit "RS Log";
                begin
                    Log.Add('ACTION(st=' + Log.Stored() + ')');
                end;
            }
        }
    }
}
codeunit 86671 "RS Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"RS Card", 'OnModifyRecordEvent', '', false, false)]
    local procedure OnModify(var Rec: Record "RS Row"; var xRec: Record "RS Row"; var AllowModify: Boolean)
    var
        Log: Codeunit "RS Log";
    begin
        Log.Add('sub');
        if Log.Raises() then
            Error('page subscriber raised');
    end;
}
codeunit 86672 "RS Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure Run(Raise: Boolean): Text
    var
        Row: Record "RS Row";
        Log: Codeunit "RS Log";
        P: TestPage "RS Card";
        O: TestPage "RS Other";
        R: Text;
    begin
        Row.DeleteAll();
        Row."Line No." := 1;
        Row.Description := 'a';
        Row.Insert();
        Commit();
        O.OpenEdit();
        P.OpenEdit();
        P.Description.SetValue('typed');
        Log.Arm(Raise);
        asserterror
        begin
            O.Ping.Invoke();
            O.Ping.Invoke();
            Log.Add('noerror st=' + Log.Stored() + ' errs=' + Format(P.ValidationErrorCount()));
            Error('X');
        end;
        R := 'e1=' + GetLastErrorText() + ' log=' + Log.Take();
        asserterror
        begin
            P.Close();
            Log.Add('closed st=' + Log.Stored());
            Error('X');
        end;
        R += 'e2=' + GetLastErrorText() + ' log2=' + Log.Take();
        exit(R);
    end;

    [Test]
    procedure PageSubscriber_Passes()
    begin
        // The asserterror rolls the save back.
        Check(Run(false), 'e1=X log=sub ACTION(st=typed) ACTION(st=typed) noerror st=typed errs=0 e2=X log2=closed st=a ');
    end;

    // M01CardError: the subscriber's Error() before the action is counted and the Close raises nothing.
    [Test]
    procedure PageSubscriber_Raises()
    begin
        Check(Run(true), 'e1=X log=sub ACTION(st=a) ACTION(st=a) noerror st=a errs=1 e2=X log2=closed st=a ');
    end;
}
