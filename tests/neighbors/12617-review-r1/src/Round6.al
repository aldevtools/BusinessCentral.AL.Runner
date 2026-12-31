// Round 7: the save before a host action fails, so the action never runs. Nothing here is measured on BC: every expected
// value is main's answer. The step is read as "error of the step|host Descr|host link field|shown line", then the close
// as "error of the close, or closed|stored Descr".

// A Document and two Cards with a linked part. Descr decides how the save fails: P, Q and F in the page's OnModifyRecord
// (Error, Error(''), TestField), T in the table's OnModify.
page 80673 "NB SR Save Doc"
{
    PageType = Document;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('the action ran');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Fail: Codeunit "NB SR Save Fail";
    begin
        Fail.InPage(Rec);
    end;
}

page 80674 "NB SR Save Card"
{
    PageType = Card;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('the action ran');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    var
        Fail: Codeunit "NB SR Save Fail";
    begin
        Fail.InPage(Rec);
    end;
}

// The Card whose save before the action is another path: it has OnAfterGetCurrRecord.
page 80675 "NB SR Save Curr Card"
{
    PageType = Card;
    SourceTable = "NB SR Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            field("Lines Of"; Rec."Lines Of") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Work)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('the action ran');
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnModifyRecord(): Boolean
    var
        Fail: Codeunit "NB SR Save Fail";
    begin
        Fail.InPage(Rec);
    end;
}

codeunit 80606 "NB SR Save Fail"
{
    procedure InPage(var Head: Record "NB SR Head")
    begin
        if Head.Descr = 'P' then
            Error('page');
        if Head.Descr = 'Q' then
            Error('');
        if Head.Descr = 'F' then
            Head.TestField("Lines Of", 'ZZ');
    end;
}

codeunit 80605 "NB SR Round 7 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Doc_PageError()
    begin
        Doc('P');
    end;

    [Test]
    procedure Doc_PageEmptyError()
    begin
        Doc('Q');
    end;

    [Test]
    procedure Doc_PageTestField()
    begin
        Doc('F');
    end;

    [Test]
    procedure Doc_TableError()
    begin
        Doc('T');
    end;

    [Test]
    procedure Card_PageError()
    begin
        Card('P');
    end;

    [Test]
    procedure Card_PageEmptyError()
    begin
        Card('Q');
    end;

    [Test]
    procedure Card_PageTestField()
    begin
        Card('F');
    end;

    [Test]
    procedure Card_TableError()
    begin
        Card('T');
    end;

    [Test]
    procedure CurrCard_PageError()
    begin
        CurrCard('P');
    end;

    [Test]
    procedure CurrCard_PageEmptyError()
    begin
        CurrCard('Q');
    end;

    [Test]
    procedure CurrCard_PageTestField()
    begin
        CurrCard('F');
    end;

    [Test]
    procedure CurrCard_TableError()
    begin
        CurrCard('T');
    end;

    local procedure Doc(Value: Text)
    var
        Host: TestPage "NB SR Save Doc";
    begin
        Data();
        OnDocument := true;
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue(Value);
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText() + '|' + Host.Descr.Value() + '|' + Host."Lines Of".Value() + '|' + Host.Lines."Line No.".Value();
        asserterror
        begin
            Host.Close();
            Error('closed|%1', Stored());
        end;
        Check(Value, GetLastErrorText());
    end;

    local procedure Card(Value: Text)
    var
        Host: TestPage "NB SR Save Card";
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue(Value);
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText() + '|' + Host.Descr.Value() + '|' + Host."Lines Of".Value() + '|' + Host.Lines."Line No.".Value();
        asserterror
        begin
            Host.Close();
            Error('closed|%1', Stored());
        end;
        Check(Value, GetLastErrorText());
    end;

    local procedure CurrCard(Value: Text)
    var
        Host: TestPage "NB SR Save Curr Card";
    begin
        Data();
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue(Value);
        asserterror
        begin
            Host.Work.Invoke();
            Error('no error');
        end;
        Got := GetLastErrorText() + '|' + Host.Descr.Value() + '|' + Host."Lines Of".Value() + '|' + Host.Lines."Line No.".Value();
        asserterror
        begin
            Host.Close();
            Error('closed|%1', Stored());
        end;
        Check(Value, GetLastErrorText());
    end;

    // H1 links D1 with lines 10, 20 and 30.
    local procedure Data()
    var
        Head: Record "NB SR Head";
        Line: Record "NB SR Line";
        Log: Codeunit "NB SR Log";
        I: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."No." := 'H1';
        Head."Lines Of" := 'D1';
        Head.Insert();
        for I := 1 to 3 do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(0);
        Log.Take();
        OnDocument := false;
    end;

    local procedure Stored(): Text
    var
        Head: Record "NB SR Head";
    begin
        Head.Get('H1');
        exit(Head.Descr);
    end;

    // Main holds the error of the save: the Invoke raises none, the page keeps the typed value and nothing is stored. The
    // Close raises nothing either on the Document with Error('').
    local procedure Check(Value: Text; Closing: Text)
    var
        Expected: Text;
        Actual: Text;
        Closed: Text;
    begin
        Closed := 'closed|';
        if (Value = 'Q') and OnDocument then
            Closed := '';
        Expected := 'no error|' + Value + '|D1|20 ' + Closed + ' ';
        Actual := Got + ' ' + Closing + ' ' + Stored();
        if Actual <> Expected then
            Error('expected [%1] got [%2]', Expected, Actual);
    end;

    var
        Got: Text;
        OnDocument: Boolean;
}
