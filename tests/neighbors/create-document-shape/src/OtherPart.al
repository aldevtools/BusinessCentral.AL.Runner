// A page with a list part and a CardPart, opened with RunPageMode = Create: step by step, the rows after every step.
// - Plain_*: main runs this open, so the page has main's rules from its open to its end: every row equals main (issue 13035).
// - Axes_*: main refuses this open. Calls on the host and a first read of the CardPart are served; every other call on the
//   CardPart refuses.
// - Lists_*: a page with list parts only, then a write into a CardPart on a stored row of an ordinary page.
// Steps: K types the host key, M a host field, C closes. CardPart: R read, W write, N New, F First, L Last, P action, c Caption,
// v Visible (Editable: PartEditable.al). List part: q read, l write, y Next, j action. X: the write on the ordinary page.
table 54797 "N12785 OPRow"
{
    fields { field(1; "No."; Code[10]) { } field(2; Name; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

table 54798 "N12785 OPDoc"
{
    fields { field(1; "No."; Code[10]) { } field(2; "Sell-to No."; Code[10]) { } field(3; Memo; Code[10]) { } }
    keys { key(PK; "No.") { } }
}

page 54806 "N12785 OPFact"
{
    PageType = CardPart;
    SourceTable = "N12785 OPRow";
    layout { area(Content) { field(Plain; Rec.Name) { } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}

page 54807 "N12785 OPLines"
{
    PageType = ListPart;
    SourceTable = "N12785 OPRow";
    layout { area(Content) { repeater(R) { field("No."; Rec."No.") { } field(Plain; Rec.Name) { } } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
}

page 54808 "N12785 OPPlain"
{
    PageType = Document;
    SourceTable = "N12785 OPDoc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Memo; Rec.Memo) { }
            part(Lines; "N12785 OPLines") { SubPageLink = "No." = field("Sell-to No."); }
        }
        area(FactBoxes) { part(Info; "N12785 OPFact") { SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54809 "N12785 OPView"
{
    PageType = Document;
    SourceTable = "N12785 OPDoc";
    SourceTableView = order(descending);
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Memo; Rec.Memo) { }
            part(Lines; "N12785 OPLines") { SubPageLink = "No." = field("Sell-to No."); }
        }
        area(FactBoxes) { part(Info; "N12785 OPFact") { SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54810 "N12785 OPLists"
{
    PageType = Document;
    SourceTable = "N12785 OPDoc";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "N12785 OPLines") { SubPageLink = "No." = field("Sell-to No."); }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54811 "N12785 OPLauncher"
{
    PageType = Card;
    SourceTable = "N12785 OPRow";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions
    {
        area(Processing)
        {
            action(NewPlain) { RunObject = page "N12785 OPPlain"; RunPageMode = Create; }
            action(NewView) { RunObject = page "N12785 OPView"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(NewLists) { RunObject = page "N12785 OPLists"; RunPageMode = Create; }
        }
    }
}

codeunit 54784 "N12785 Other Part"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Launch(BlankRow: Boolean; var L: TestPage "N12785 OPLauncher")
    var
        R: Record "N12785 OPRow";
        D: Record "N12785 OPDoc";
    begin
        D.DeleteAll();
        R.DeleteAll();
        if BlankRow then
            Row('', 'B');
        Row('H2', 'H');
        Row('H3', 'T');
        D."No." := 'D9';
        D."Sell-to No." := 'H3';
        D.Insert();
        Commit();
        L.OpenView();
        L.GoToKey('H2');
    end;

    local procedure Row(No: Code[10]; Name: Code[10])
    var
        R: Record "N12785 OPRow";
    begin
        R."No." := No;
        R.Name := Name;
        R.Insert();
    end;

    local procedure State(): Text
    var
        R: Record "N12785 OPRow";
        D: Record "N12785 OPDoc";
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

    local procedure StoredRowWrite()
    var
        P: TestPage "N12785 OPPlain";
    begin
        P.OpenEdit();
        P.GoToKey('D9');
        P.Info.Plain.SetValue('Z9');
        P.Close();
    end;

    local procedure Plain(BlankRow: Boolean; Steps: Text)
    var
        L: TestPage "N12785 OPLauncher";
        P: TestPage "N12785 OPPlain";
        T: Text;
        I: Integer;
    begin
        Launch(BlankRow, L);
        P.Trap();
        L.NewPlain.Invoke();
        for I := 1 to StrLen(Steps) do begin
            T += ' ' + CopyStr(Steps, I, 1) + ':';
            case CopyStr(Steps, I, 1) of
                'K': P."No.".SetValue('A1');
                'M': P.Memo.SetValue('M1');
                'R': T += P.Info.Plain.Value;
                'W': P.Info.Plain.SetValue('N1');
                'N': P.Info.New();
                'F': T += Format(P.Info.First());
                'L': T += Format(P.Info.Last());
                'P': P.Info.Act.Invoke();
                'q': T += P.Lines.Plain.Value;
                'l': P.Lines.Plain.SetValue('L1');
                'y': T += Format(P.Lines.Next());
                'j': P.Lines.Act.Invoke();
                'C': P.Close();
                'X': StoredRowWrite();
            end;
            T += State();
        end;
        Error('no <%1>', T);
    end;

    local procedure Axes(Steps: Text)
    var
        L: TestPage "N12785 OPLauncher";
        P: TestPage "N12785 OPView";
        T: Text;
        I: Integer;
    begin
        Launch(false, L);
        P.Trap();
        L.NewView.Invoke();
        for I := 1 to StrLen(Steps) do begin
            T += ' ' + CopyStr(Steps, I, 1) + ':';
            case CopyStr(Steps, I, 1) of
                'K': P."No.".SetValue('A1');
                'M': P.Memo.SetValue('M1');
                'R': T += P.Info.Plain.Value;
                'c': T += P.Info.Plain.Caption;
                'v': T += Format(P.Info.Plain.Visible());
                'W': P.Info.Plain.SetValue('N1');
                'N': P.Info.New();
                'F': T += Format(P.Info.First());
                'L': T += Format(P.Info.Last());
                'P': P.Info.Act.Invoke();
                'q': T += P.Lines.Plain.Value;
                'l': P.Lines.Plain.SetValue('L1');
                'y': T += Format(P.Lines.Next());
                'j': P.Lines.Act.Invoke();
                'C': P.Close();
                'X': StoredRowWrite();
            end;
            T += State();
        end;
        Error('no <%1>', T);
    end;

    local procedure Lists(Steps: Text)
    var
        L: TestPage "N12785 OPLauncher";
        P: TestPage "N12785 OPLists";
        T: Text;
        I: Integer;
    begin
        Launch(false, L);
        P.Trap();
        L.NewLists.Invoke();
        for I := 1 to StrLen(Steps) do begin
            T += ' ' + CopyStr(Steps, I, 1) + ':';
            case CopyStr(Steps, I, 1) of
                'l': P.Lines.Plain.SetValue('L1');
                'j': P.Lines.Act.Invoke();
                'X': StoredRowWrite();
            end;
            T += State();
        end;
        Error('no <%1>', T);
    end;

    [Test] procedure Plain_New_Close_X() begin Plain(false, 'NCX'); end;
    [Test] procedure Plain_New_Key_Write() begin Plain(false, 'NKWC'); end;
    [Test] procedure Plain_New_ListRead() begin Plain(false, 'NqC'); end;
    [Test] procedure Plain_New_Last() begin Plain(false, 'NLC'); end;
    [Test] procedure Plain_Read() begin Plain(false, 'RC'); end;
    [Test] procedure Plain_Write() begin Plain(false, 'WC'); end;
    [Test] procedure Plain_Key_Memo_Write() begin Plain(false, 'KMWC'); end;
    [Test] procedure Plain_Key_PartAction_ListRead() begin Plain(false, 'KPqC'); end;
    [Test] procedure Plain_Key_PartAction_Read() begin Plain(false, 'KPRC'); end;
    [Test] procedure Plain_Key_PartAction_Read_Write() begin Plain(false, 'KPRWC'); end;
    [Test] procedure Plain_Key_ListAction_Read() begin Plain(false, 'KjRC'); end;
    [Test] procedure Plain_Key_ListWrite_Write() begin Plain(false, 'KlWC'); end;
    [Test] procedure PlainBlank_Write() begin Plain(true, 'WC'); end;
    [Test] procedure PlainBlank_New_Write() begin Plain(true, 'NWC'); end;
    [Test] procedure PlainBlank_Read_Key_ListNext() begin Plain(true, 'RKyC'); end;
    [Test] procedure PlainBlank_Read_Key_First() begin Plain(true, 'RKFC'); end;
    [Test] procedure PlainBlank_Read_Key_Last_Write() begin Plain(true, 'RKLWC'); end;
    [Test] procedure PlainBlank_Read_Key_PartAction_Read() begin Plain(true, 'RKPRC'); end;
    [Test] procedure PlainBlank_Read_Key_ListAction_Read() begin Plain(true, 'RKjRC'); end;
    [Test] procedure PlainBlank_Read_Key_ListWrite() begin Plain(true, 'RKlC'); end;

    [Test] procedure Axes_Close() begin Axes('C'); end;
    [Test] procedure Axes_Key_Memo_Close() begin Axes('KMC'); end;
    [Test] procedure Axes_Read() begin Axes('RC'); end;
    [Test] procedure Axes_Caption() begin Axes('cC'); end;
    [Test] procedure Axes_Visible() begin Axes('vC'); end;
    [Test] procedure Axes_Refused_ReadAfterContentListRead() begin Axes('qR'); end;
    [Test] procedure Axes_Key_Read() begin Axes('KRcv'); end;
    [Test] procedure Axes_Refused_Write() begin Axes('WC'); end;
    [Test] procedure Axes_Refused_New() begin Axes('NC'); end;
    [Test] procedure Axes_Refused_First() begin Axes('FC'); end;
    [Test] procedure Axes_Refused_Last() begin Axes('LC'); end;
    [Test] procedure Axes_Refused_PartAction() begin Axes('PC'); end;
    [Test] procedure Axes_Refused_ReadOfStoredHost() begin Axes('KMRC'); end;
    [Test] procedure Axes_Refused_ReadAfterListNext() begin Axes('yRC'); end;
    [Test] procedure Axes_Refused_ReadAfterListAction() begin Axes('jRC'); end;
    [Test] procedure Axes_Refused_ReadAfterListWrite() begin Axes('lRC'); end;
    // The refusal belongs to the page: a CardPart of another page is written as always.
    [Test] procedure Axes_Close_X() begin Axes('CX'); end;

    [Test] procedure Lists_Write_X() begin Lists('lX'); end;
    [Test] procedure Lists_Action_X() begin Lists('jX'); end;
}
