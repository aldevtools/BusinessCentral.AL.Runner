// Every test ends with Error(<trace>), so a trace that the head changes, or gives where main refuses, shows as a difference.
codeunit 54701 "NHE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NHE Log";

    local procedure Init(Stored: Boolean)
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        if Stored then begin
            Host."No." := 'H1';
            Host.Insert();
        end;
        Log.Reset();
    end;

    local procedure Stop()
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
        Lines: Text;
    begin
        if Line.FindSet() then
            repeat
                Lines += Line."Host No." + '/' + Format(Line."Line No.") + '/' + Line.Description + ',';
            until Line.Next() = 0;
        Error('%1 hosts=%2 lines=%3', Log.Take(), Host.Count(), Lines);
    end;

    // The reporter's shape: New() on a document whose linked list part shows no row, then the header, then a line.
    [Test]
    procedure DocOpenNewNewHeaderLine()
    var
        P: TestPage "NHE Doc";
    begin
        Init(false);
        P.OpenNew();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P."No.".SetValue('D1');
        P.Name.SetValue('x');
        P.Lines.Description.SetValue('line');
        P.Close();
        Stop();
    end;

    [Test]
    procedure DocOpenEditNewHeaderLine()
    var
        P: TestPage "NHE Doc";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P."No.".SetValue('D1');
        P.Lines.Description.SetValue('line');
        P.Close();
        Stop();
    end;

    [Test]
    procedure DocTypedNewRelinks()
    var
        P: TestPage "NHE Doc";
    begin
        Init(false);
        P.OpenNew();
        P."No.".SetValue('D1');
        Log.Add('|');
        P.New();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure UnlinkedPartWithRows()
    var
        Line: Record "NHE Line";
        P: TestPage "NHE Doc Unlinked";
    begin
        Init(true);
        Line."Host No." := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        Log.Reset();
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure PartWithoutAutoSplitKey()
    var
        P: TestPage "NHE Doc Plain";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Stop();
    end;

    [Test]
    procedure PartWithOnFindRecord()
    var
        P: TestPage "NHE Doc Find";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Stop();
    end;

    [Test]
    procedure PartOnTemporarySource()
    var
        P: TestPage "NHE Doc Temp";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Stop();
    end;

    [Test]
    procedure CardPartOnHost()
    var
        P: TestPage "NHE Doc CardPart";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Stop();
    end;

    [Test]
    procedure PartWithTwoLinks()
    var
        P: TestPage "NHE Doc Two Links";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Stop();
    end;

    [Test]
    procedure PartWithProvider()
    var
        P: TestPage "NHE Doc Provider";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Stop();
    end;

    [Test]
    procedure NewOnThePartItself()
    var
        P: TestPage "NHE Doc";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.Lines.New();
        P.Close();
        Stop();
    end;

    [Test]
    procedure ViewOpenedHostNewThenKey()
    var
        P: TestPage "NHE Doc";
    begin
        Init(false);
        P.OpenView();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P."No.".SetValue('D1');
        P.Close();
        Stop();
    end;
}
