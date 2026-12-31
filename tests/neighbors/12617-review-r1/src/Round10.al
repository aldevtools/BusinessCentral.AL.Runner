// A call in the part after an action on an unsaved edit does not bring the host moves back into the served rule: the
// expected values are main's answer, forward and back.
page 80660 "NB SR Edit Read Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

page 80661 "NB SR Edit Both Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80604 "NB SR Round 10 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure Edited_First_Read()
    begin
        RunRead('first', 'r2 r4 r6 r2 => 2 | r5 r3 r1 => 1');
    end;

    [Test]
    procedure Edited_Next_Read()
    begin
        RunRead('next', 'r2 r4 r6 r2 => 2 | r5 r3 r1 => 1');
    end;

    [Test]
    procedure Edited_GoToKey_Read()
    begin
        RunRead('gotokey', 'r2 r4 r6 r2 => 2 | r5 r3 r1 => 1');
    end;

    [Test]
    procedure Edited_SetFilter_Read()
    begin
        RunRead('setfilter', 'r2 => 2 | r3 r1 => 1');
    end;

    [Test]
    procedure Edited_First_Both()
    begin
        RunBoth('first', 'r2 r4 r6 r2 r2 c2 => 2 | r5 r3 r1 r5 r5 c5 => 5');
    end;

    [Test]
    procedure Edited_Next_Both()
    begin
        RunBoth('next', 'r2 r4 r6 r2 r2 c2 => 2 | r5 r3 r1 r5 r5 c5 => 5');
    end;

    [Test]
    procedure Edited_GoToKey_Both()
    begin
        RunBoth('gotokey', 'r2 r4 r6 r2 r2 c2 => 2 | r5 r3 r1 r5 r5 c5 => 5');
    end;

    [Test]
    procedure Edited_SetFilter_Both()
    begin
        RunBoth('setfilter', 'r2 r2 c2 => 2 | r3 r1 r3 r3 c3 => 3');
    end;

    [Test]
    procedure Edited_ActionAfterHostLeftRow_Read()
    var
        Host: TestPage "NB SR Edit Read Doc";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Descr.SetValue('x');
        Host.Act.Invoke();
        Host.Next();
        Host.Lines.GoToKey(4);
        Log.Take();
        Host.Act.Invoke();
        Check('A E r2 r4 r6 r2 => 2',Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure RunRead(Call: Text; Expected: Text)
    var
        Host: TestPage "NB SR Edit Read Doc";
        Forward: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Descr.SetValue('x');
        Host.Act.Invoke();
        case Call of
            'first':
                Host.Lines.First();
            'next':
                Host.Lines.Next();
            'gotokey':
                Host.Lines.GoToKey(3);
            'setfilter':
                Host.Lines.Filter.SetFilter("Line No.", '..3');
        end;
        Log.Take();
        Host.Next();
        Forward := Log.Take() + ' => ' + Host.Lines."Line No.".Value();
        Host.Previous();
        Check(Expected, Forward + ' | ' + Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure RunBoth(Call: Text; Expected: Text)
    var
        Host: TestPage "NB SR Edit Both Doc";
        Forward: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Descr.SetValue('x');
        Host.Act.Invoke();
        case Call of
            'first':
                Host.Lines.First();
            'next':
                Host.Lines.Next();
            'gotokey':
                Host.Lines.GoToKey(3);
            'setfilter':
                Host.Lines.Filter.SetFilter("Line No.", '..3');
        end;
        Log.Take();
        Host.Next();
        Forward := Log.Take() + ' => ' + Host.Lines."Line No.".Value();
        Host.Previous();
        Check(Expected, Forward + ' | ' + Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('OBS:%1;END', Actual);
    end;

    // D1 has 1, 3, 5 and D2 has 2, 4, 6.
    local procedure Initialize()
    var
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
        for I := 1 to 6 do begin
            Line."Line No." := I;
            if I mod 2 = 1 then
                Line."Doc No." := 'D1'
            else
                Line."Doc No." := 'D2';
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(0);
        Log.Take();
    end;
}
