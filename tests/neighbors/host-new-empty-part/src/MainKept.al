// Shapes that main answers: in their own codeunit, so no refused test runs before them.
codeunit 54702 "NHE Main Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NHE Log";

    local procedure Init(StoredLine: Boolean)
    var
        Host: Record "NHE Host";
        Line: Record "NHE Line";
    begin
        Host.DeleteAll();
        Line.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        if StoredLine then begin
            Line."Host No." := 'H1';
            Line."Line No." := 10000;
            Line.Insert();
        end;
        Log.Reset();
    end;

    local procedure Stop()
    begin
        Error('%1', Log.Take());
    end;

    // An unlinked part that shows a stored row: it is not a part with no row.
    [Test]
    procedure UnlinkedPartWithRows()
    var
        P: TestPage "NHE Doc Unlinked";
    begin
        Init(true);
        P.OpenEdit();
        Log.Add('|');
        P.New();
        Log.Add('|');
        P.Close();
        Stop();
    end;

    [Test]
    procedure CardPartOnHost()
    var
        P: TestPage "NHE Doc CardPart";
    begin
        Init(false);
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
        Init(false);
        P.OpenEdit();
        Log.Add('|');
        P.Lines.New();
        P.Close();
        Stop();
    end;
}
