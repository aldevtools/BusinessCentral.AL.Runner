// The save before an action changes the link of the part (the host's OnModifyRecord sets the link field), alone and with a second part linked
// by Provider: the action ends without an error, with Error(''), with an error, and with an error after a Commit.
page 80680 "NB SR Modify Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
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

    trigger OnModifyRecord(): Boolean
    begin
        Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80681 "NB SR Modify Chain Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
            part(Sub; "NB SR Read 2")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Line No." = field("Line No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Quiet)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('');
                end;
            }
            action(Fail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Error('boom');
                end;
            }
            action(CommitFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Commit();
                    Error('boom');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80682 "NB SR Modify Both Host"
{
    PageType = Document;
    SourceTable = "NB SR Link Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("Lines Of"); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CommitFail)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    Commit();
                    Error('boom');
                end;
            }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        Rec."Lines Of" := 'D2';
    end;

    var
        Log: Codeunit "NB SR Log";
}

codeunit 80680 "NB SR Round 13 Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    [Test]
    procedure SaveChangesLink_Action_LandsFromHeldLine()
    var
        Host: TestPage "NB SR Modify Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue('x');
        Log.Take();
        Host.Act.Invoke();
        Check('r3 A E r4 r6 r4 r2 => 4', Log.Take() + ' => ' + Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure SaveChangesLink_EmptyError_ProviderPartFollows()
    var
        Host: TestPage "NB SR Modify Chain Host";
    begin
        OpenAndEdit(Host);
        Host.Quiet.Invoke();
        Check('r3 A E r4 r6 r4 r2 s4 => 4/4', Log.Take() + ' => ' + Shown(Host));
    end;

    [Test]
    procedure SaveChangesLink_Error_ProviderPartReadLoadsOldLink()
    var
        Host: TestPage "NB SR Modify Chain Host";
        Before: Text;
    begin
        OpenAndEdit(Host);
        asserterror Host.Fail.Invoke();
        Before := Log.Take();
        Check('r3 A E => 3/3 r3 r5 r3 r1 s3', Before + ' => ' + Shown(Host) + ' ' + Log.Take());
    end;

    [Test]
    procedure SaveChangesLink_ErrorAfterCommit_ProviderPartReadLoadsNewLink()
    var
        Host: TestPage "NB SR Modify Chain Host";
        Before: Text;
        First: Text;
    begin
        OpenAndEdit(Host);
        asserterror Host.CommitFail.Invoke();
        Before := Log.Take();
        First := Shown(Host);
        Check('r3 A E => 3/4 r4 r6 r4 r2 s4 => 4/4', Before + ' => ' + First + ' ' + Log.Take() + ' => ' + Shown(Host));
    end;

    [Test]
    procedure SaveChangesLink_ErrorAfterCommit_FirstGoesToNewLink()
    var
        Host: TestPage "NB SR Modify Both Host";
        Shown: Text;
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue('x');
        asserterror Host.CommitFail.Invoke();
        Shown := Host.Lines."Line No.".Value();
        Host.Lines.First();
        Check('3 => 2', Shown + ' => ' + Host.Lines."Line No.".Value());
    end;

    local procedure OpenAndEdit(var Host: TestPage "NB SR Modify Chain Host")
    begin
        Initialize();
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(3);
        Host.Descr.SetValue('x');
        Log.Take();
    end;

    local procedure Shown(var Host: TestPage "NB SR Modify Chain Host") Result: Text
    begin
        Result := Host.Lines."Line No.".Value();
        Result += '/' + Host.Sub."Line No.".Value();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('OBS:%1;END', Actual);
    end;

    // D1 has 1, 3, 5 and D2 has 2, 4, 6.
    local procedure Initialize()
    var
        Doc: Record "NB SR Link Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc."Lines Of" := 'D1';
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
