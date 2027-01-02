// A test write into a CardPart in the FactBoxes of a page opened with RunPageMode = Create. The first five tests are the cells of
// corpus-pr3246:"RPM Create Part Card Write"; the calls after the write, and a part without a row, have no cell.
table 54793 "N12785 CPRow"
{
    fields { field(1; "No."; Code[10]) { } field(2; Name; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

table 54794 "N12785 CPDoc"
{
    fields { field(1; "No."; Code[10]) { } field(2; "Sell-to No."; Code[10]) { } field(3; Memo; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

page 54791 "N12785 CPFact"
{
    PageType = CardPart;
    SourceTable = "N12785 CPRow";
    layout
    {
        area(Content)
        {
            field(Plain; Rec.Name) { }
            field(Saves; Rec.Name) { trigger OnValidate() begin CurrPage.SaveRecord(); end; }
        }
    }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}

page 54798 "N12785 CPDocument"
{
    PageType = Document;
    SourceTable = "N12785 CPDoc";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } field(Memo; Rec.Memo) { } }
        area(FactBoxes) { part(Info; "N12785 CPFact") { SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54799 "N12785 CPLauncher"
{
    PageType = Card;
    SourceTable = "N12785 CPRow";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions { area(Processing) { action(NewDoc) { RunObject = page "N12785 CPDocument"; RunPageMode = Create; } } }
}

codeunit 54782 "N12785 Card Part Write"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Open(var P: TestPage "N12785 CPDocument"; BlankRow: Boolean; LinkedRow: Boolean)
    var
        R: Record "N12785 CPRow";
        D: Record "N12785 CPDoc";
        Launch: TestPage "N12785 CPLauncher";
    begin
        D.DeleteAll();
        R.DeleteAll();
        if BlankRow then begin
            R."No." := '';
            R.Name := 'B';
            R.Insert();
        end;
        if LinkedRow then begin
            R."No." := 'H2';
            R.Name := 'H';
            R.Insert();
        end;
        Commit();
        Launch.OpenView();
        P.Trap();
        Launch.NewDoc.Invoke();
    end;

    local procedure State(): Text
    var
        R: Record "N12785 CPRow";
        D: Record "N12785 CPDoc";
        T: Text;
    begin
        if R.FindSet() then
            repeat
                T += StrSubstNo('[%1,%2]', R."No.", R.Name);
            until R.Next() = 0;
        T += ' hosts ';
        if D.FindSet() then
            repeat
                T += StrSubstNo('[%1,%2]', D."No.", D."Sell-to No.");
            until D.Next() = 0;
        exit(T);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual <%1>', Actual);
    end;

    [Test]
    procedure ReadWriteClose()
    var
        P: TestPage "N12785 CPDocument";
        Shown: Text;
    begin
        Open(P, true, true);
        Shown := P.Info.Plain.Value;
        P.Info.Plain.SetValue('N1');
        P.Close();
        Check(Shown + ' ' + State(), 'H [,B][H2,H] hosts [,H2]');
    end;

    [Test]
    procedure WriteClose()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P.Info.Plain.SetValue('N1');
        P.Close();
        Check(State(), '[,B][H2,H] hosts [,H2]');
    end;

    [Test]
    procedure WriteReadBack()
    var
        P: TestPage "N12785 CPDocument";
        First: Text;
        Back: Text;
    begin
        Open(P, true, true);
        P.Info.Plain.SetValue('N1');
        First := State();
        Back := P.Info.Plain.Value;
        P.Info.Plain.SetValue('N2');
        Check(First + Back + State(), '[,B][H2,H] hosts [,H2]N1[,B][H2,H] hosts [,H2]');
        P.Close();
        Check(State(), '[,B][H2,H] hosts [,H2]');
    end;

    [Test]
    procedure HostFirstThenWrite()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P.Memo.SetValue('M1');
        P.Info.Plain.SetValue('N1');
        P.Close();
        Check(State(), '[,B][H2,H] hosts [,H2]');
    end;

    [Test]
    procedure HostKeyThenWrite()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P."No.".SetValue('A1');
        P.Info.Plain.SetValue('N1');
        P.Close();
        Check(State(), '[,B][H2,H] hosts [A1,H2]');
    end;

    [Test]
    procedure WriteThenPartAction()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P.Info.Plain.SetValue('N1');
        P.Info.Act.Invoke();
        Error('no <%1>', State());
    end;

    [Test]
    procedure WriteThenHostField()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P.Info.Plain.SetValue('N1');
        P.Memo.SetValue('M1');
        Error('no <%1>', State());
    end;

    [Test]
    procedure WriteThenMove()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P.Info.Plain.SetValue('N1');
        if P.Info.First() then;
        Error('no <%1>', State());
    end;

    [Test]
    procedure ReadThenSavingWrite()
    var
        P: TestPage "N12785 CPDocument";
        Shown: Text;
    begin
        Open(P, true, true);
        Shown := P.Info.Plain.Value;
        P.Info.Saves.SetValue('N1');
        P.Close();
        Error('no <%1 %2>', Shown, State());
    end;

    [Test]
    procedure WriteWithoutRow()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, false, false);
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1>', State());
    end;

    [Test]
    procedure WriteOverBlankRowOnly()
    var
        P: TestPage "N12785 CPDocument";
        Shown: Text;
    begin
        Open(P, true, false);
        Shown := P.Info.Plain.Value;
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1 %2>', Shown, State());
    end;

    [Test]
    procedure StoredHostKept()
    var
        P: TestPage "N12785 CPDocument";
        R: Record "N12785 CPRow";
        D: Record "N12785 CPDoc";
    begin
        D.DeleteAll();
        R.DeleteAll();
        R."No." := 'H2';
        R.Name := 'H';
        R.Insert();
        D."No." := 'D1';
        D."Sell-to No." := 'H2';
        D.Insert();
        P.OpenEdit();
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1>', State());
    end;
}
