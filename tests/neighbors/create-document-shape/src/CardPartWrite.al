// A test write into a CardPart of a page opened with RunPageMode = Create, and the part calls around it. The first move, write
// or action on any part of a page that has a CardPart ends the create rules, so all these rows give main's answer (runner issue
// 13035). After a step that only the create rules serve, the write refuses for the rest of the test method.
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

page 54802 "N12785 CPContent"
{
    PageType = Document;
    SourceTable = "N12785 CPDoc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Memo; Rec.Memo) { }
            part(Info; "N12785 CPFact") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

table 54796 "N12785 CPLine"
{
    fields { field(1; "No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Name; Code[10]) { } }
    keys { key(PK; "No.", "Line No.") { } }
}

page 54803 "N12785 CPLines"
{
    PageType = ListPart;
    SourceTable = "N12785 CPRow";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Plain; Rec.Name) { } } } }
}

page 54804 "N12785 CPMany"
{
    PageType = ListPart;
    SourceTable = "N12785 CPLine";
    layout { area(Content) { repeater(R) { field(Plain; Rec.Name) { } } } }
}

// A list part, a CardPart and a part linked through the list part.
page 54805 "N12785 CPThree"
{
    PageType = Document;
    SourceTable = "N12785 CPDoc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Memo; Rec.Memo) { }
            part(Lines; "N12785 CPLines") { SubPageLink = "No." = field("Sell-to No."); }
        }
        area(FactBoxes)
        {
            part(Info; "N12785 CPFact") { SubPageLink = "No." = field("Sell-to No."); }
            part(Sub; "N12785 CPMany") { Provider = Lines; SubPageLink = "No." = field("No."); }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54799 "N12785 CPLauncher"
{
    PageType = Card;
    SourceTable = "N12785 CPRow";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions
    {
        area(Processing)
        {
            action(NewDoc) { RunObject = page "N12785 CPDocument"; RunPageMode = Create; }
            action(NewContent) { RunObject = page "N12785 CPContent"; RunPageMode = Create; }
            action(NewThree) { RunObject = page "N12785 CPThree"; RunPageMode = Create; }
        }
    }
}

codeunit 54782 "N12785 Card Part Write"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Rows(BlankRow: Boolean; LinkedRow: Boolean)
    var
        R: Record "N12785 CPRow";
        D: Record "N12785 CPDoc";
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
    end;

    local procedure Open(var P: TestPage "N12785 CPDocument"; BlankRow: Boolean; LinkedRow: Boolean)
    var
        Launch: TestPage "N12785 CPLauncher";
    begin
        Rows(BlankRow, LinkedRow);
        Launch.OpenView();
        P.Trap();
        Launch.NewDoc.Invoke();
    end;

    local procedure OpenContent(var P: TestPage "N12785 CPContent"; BlankRow: Boolean)
    var
        Launch: TestPage "N12785 CPLauncher";
    begin
        Rows(BlankRow, true);
        Launch.OpenView();
        P.Trap();
        Launch.NewContent.Invoke();
    end;

    local procedure OpenThree(var P: TestPage "N12785 CPThree")
    var
        L: Record "N12785 CPLine";
        Launch: TestPage "N12785 CPLauncher";
    begin
        Rows(false, true);
        L.DeleteAll();
        L."No." := 'H2';
        L.Name := 'L';
        L.Insert();
        Commit();
        Launch.OpenView();
        P.Trap();
        Launch.NewThree.Invoke();
    end;

    // No row of the blank key; the host key and a host field are typed, then the part is written.
    local procedure KeyMemoWrite(var P: TestPage "N12785 CPDocument")
    begin
        Open(P, false, true);
        P."No.".SetValue('A1');
        P.Memo.SetValue('M1');
        P.Info.Plain.SetValue('N1');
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
                T += StrSubstNo('[%1,%2,%3]', D."No.", D."Sell-to No.", D.Memo);
            until D.Next() = 0;
        exit(T);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual <%1>', Actual);
    end;

    [Test]
    procedure WriteClose()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, true, true);
        P.Info.Plain.SetValue('N1');
        P.Close();
        Check(State(), '[,B][H2,H] hosts [,H2,]');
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
        Check(State(), '[,B][H2,H] hosts [,H2,M1]');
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
        Check(State(), '[,B][H2,H] hosts [A1,H2,]');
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
    procedure KeyMemoWriteThenAssert()
    var
        P: TestPage "N12785 CPDocument";
    begin
        KeyMemoWrite(P);
        P.Info.Plain.AssertEquals('N1');
        Error('no <%1>', State());
    end;

    [Test]
    procedure KeyMemoWriteThenHostField()
    var
        P: TestPage "N12785 CPDocument";
    begin
        KeyMemoWrite(P);
        P.Memo.SetValue('M2');
        Error('no <%1>', State());
    end;

    [Test]
    procedure KeyMemoWriteThenPartAction()
    var
        P: TestPage "N12785 CPDocument";
    begin
        KeyMemoWrite(P);
        P.Info.Act.Invoke();
        Error('no <%1>', State());
    end;

    [Test]
    procedure KeyMemoWriteThenMove()
    var
        P: TestPage "N12785 CPDocument";
    begin
        KeyMemoWrite(P);
        if P.Info.First() then;
        Error('no <%1>', State());
    end;

    [Test]
    procedure ContentWriteClose()
    var
        P: TestPage "N12785 CPContent";
    begin
        OpenContent(P, true);
        P.Info.Plain.SetValue('N1');
        P.Close();
        Check(State(), '[,B][H2,H] hosts [,H2,]');
    end;

    [Test]
    procedure ContentKeyMemoWriteThenHostField()
    var
        P: TestPage "N12785 CPContent";
    begin
        OpenContent(P, false);
        P."No.".SetValue('A1');
        P.Memo.SetValue('M1');
        P.Info.Plain.SetValue('N1');
        P.Memo.SetValue('M2');
        Error('no <%1>', State());
    end;

    [Test]
    procedure PartActionThenWrite()
    var
        P: TestPage "N12785 CPDocument";
    begin
        Open(P, false, true);
        P."No.".SetValue('A1');
        P.Info.Act.Invoke();
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1>', State());
    end;

    [Test]
    procedure PartMoveThenWrite()
    var
        P: TestPage "N12785 CPDocument";
        Found: Boolean;
    begin
        Open(P, false, true);
        P."No.".SetValue('A1');
        Found := P.Info.Last();
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1 %2>', Found, State());
    end;

    [Test]
    procedure ListWriteThenWrite()
    var
        P: TestPage "N12785 CPThree";
    begin
        OpenThree(P);
        P."No.".SetValue('A1');
        P.Lines.Plain.SetValue('N1');
        P.Info.Plain.SetValue('N2');
        P.Close();
        Error('no <%1>', State());
    end;

    [Test]
    procedure ListMoveThenClose()
    var
        P: TestPage "N12785 CPThree";
        Found: Boolean;
    begin
        OpenThree(P);
        P."No.".SetValue('A1');
        Found := P.Lines.First();
        P.Close();
        Error('no <%1 %2>', Found, State());
    end;

    [Test]
    procedure WriteThenProviderPartRead()
    var
        P: TestPage "N12785 CPThree";
        Seen: Text;
    begin
        OpenThree(P);
        P."No.".SetValue('A1');
        P.Info.Plain.SetValue('N1');
        Seen := P.Sub.Plain.Value();
        P.Close();
        Error('no <%1 %2>', Seen, State());
    end;

    // The first page closes over a row of the blank key. Opening the variable again is the step only the create rules serve.
    [Test]
    procedure BlankRowPageThenStoredHostWrite()
    var
        P: TestPage "N12785 CPDocument";
        D: Record "N12785 CPDoc";
    begin
        Open(P, true, true);
        P.Close();
        D.DeleteAll();
        D."No." := 'D1';
        D."Sell-to No." := 'H2';
        D.Insert();
        Commit();
        P.OpenEdit();
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1>', State());
    end;

    [Test]
    procedure StoredHostKept()
    var
        P: TestPage "N12785 CPDocument";
        D: Record "N12785 CPDoc";
    begin
        Rows(false, true);
        D."No." := 'D1';
        D."Sell-to No." := 'H2';
        D.Insert();
        P.OpenEdit();
        P.Info.Plain.SetValue('N1');
        P.Close();
        Error('no <%1>', State());
    end;
}
