// Editable() of a part and of its fields on a page opened with RunPageMode = Create (corpus PR 3246, "RPM Create Part Editable").
// - Lists_*: list parts, an action without a link. Main runs this open and says Yes for the FactBox; BC says No.
// - Cards_*: card parts, an action with a link onto a page with SourceTableView. Main refuses this open.
// - Other_*: the same pages on a row no Create action started: every row equals main.
// Steps: K types the host key, M a host field, G goes to a stored host. FactBox: b field, B part, x variable field. Content part:
// d field, D part, o field of a part without a row.
page 54812 "N12785 OELists"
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
        area(FactBoxes) { part(Info; "N12785 OPLines") { SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54813 "N12785 OECards"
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
            part(Lines; "N12785 OEFact") { SubPageLink = "No." = field("Sell-to No."); }
            part(Empty; "N12785 OEFact") { SubPageLink = "No." = field(Memo); }
        }
        area(FactBoxes) { part(Info; "N12785 OEFact") { SubPageLink = "No." = field("Sell-to No."); } }
    }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'H2'; end;
}

page 54814 "N12785 OELauncher"
{
    PageType = Card;
    SourceTable = "N12785 OPRow";
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions
    {
        area(Processing)
        {
            action(NewLists) { RunObject = page "N12785 OELists"; RunPageMode = Create; }
            action(NewCards) { RunObject = page "N12785 OECards"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
        }
    }
}

page 54815 "N12785 OEFact"
{
    PageType = CardPart;
    SourceTable = "N12785 OPRow";
    layout { area(Content) { field(Plain; Rec.Name) { } field(Shown; Shown) { } } }

    var
        Shown: Code[10];
}

codeunit 54786 "N12785 Part Editable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Launch(var L: TestPage "N12785 OELauncher")
    var
        R: Record "N12785 OPRow";
        D: Record "N12785 OPDoc";
    begin
        D.DeleteAll();
        R.DeleteAll();
        R."No." := 'H2';
        R.Name := 'H';
        R.Insert();
        D."No." := 'D9';
        D."Sell-to No." := 'H2';
        D.Insert();
        Commit();
        L.OpenView();
        L.GoToKey('H2');
    end;

    local procedure ListSteps(var P: TestPage "N12785 OELists"; Steps: Text)
    var
        T: Text;
        I: Integer;
    begin
        for I := 1 to StrLen(Steps) do begin
            T += ' ' + CopyStr(Steps, I, 1) + ':';
            case CopyStr(Steps, I, 1) of
                'K': P."No.".SetValue('A1');
                'M': P.Memo.SetValue('M1');
                'G': T += Format(P.GoToKey('D9'));
                'b': T += Format(P.Info.Plain.Editable());
                'B': T += Format(P.Info.Editable());
                'd': T += Format(P.Lines.Plain.Editable());
                'D': T += Format(P.Lines.Editable());
            end;
        end;
        Error('no <%1>', T);
    end;

    local procedure Lists(Steps: Text)
    var
        L: TestPage "N12785 OELauncher";
        P: TestPage "N12785 OELists";
    begin
        Launch(L);
        P.Trap();
        L.NewLists.Invoke();
        ListSteps(P, Steps);
    end;

    local procedure Cards(Steps: Text)
    var
        L: TestPage "N12785 OELauncher";
        P: TestPage "N12785 OECards";
        T: Text;
        I: Integer;
    begin
        Launch(L);
        P.Trap();
        L.NewCards.Invoke();
        for I := 1 to StrLen(Steps) do begin
            T += ' ' + CopyStr(Steps, I, 1) + ':';
            case CopyStr(Steps, I, 1) of
                'K': P."No.".SetValue('A1');
                'b': T += Format(P.Info.Plain.Editable());
                'B': T += Format(P.Info.Editable());
                'x': T += Format(P.Info.Shown.Editable());
                'd': T += Format(P.Lines.Plain.Editable());
                'o': T += Format(P.Empty.Plain.Editable());
            end;
        end;
        Error('no <%1>', T);
    end;

    // First, before a test main refuses.
    [Test]
    procedure Other_Lists_OpenNew()
    var
        L: TestPage "N12785 OELauncher";
        P: TestPage "N12785 OELists";
    begin
        Launch(L);
        P.OpenNew();
        ListSteps(P, 'bBd');
    end;

    [Test]
    procedure Other_Lists_OpenEdit()
    var
        L: TestPage "N12785 OELauncher";
        P: TestPage "N12785 OELists";
    begin
        Launch(L);
        P.OpenEdit();
        ListSteps(P, 'bBd');
    end;

    [Test] procedure Lists_Field() begin Lists('b'); end;
    [Test] procedure Lists_Part() begin Lists('B'); end;
    [Test] procedure Lists_Key_Field() begin Lists('Kb'); end;
    [Test] procedure Lists_Memo_Field() begin Lists('Mb'); end;
    [Test] procedure Lists_Content() begin Lists('dD'); end;
    [Test] procedure Other_Lists_MovedToStoredRow() begin Lists('GbB'); end;

    [Test] procedure Cards_Field() begin Cards('b'); end;
    [Test] procedure Cards_Key_Part() begin Cards('KB'); end;
    [Test] procedure Cards_Content() begin Cards('d'); end;
    [Test] procedure Cards_Refused_ContentWithoutRow() begin Cards('o'); end;
    [Test] procedure Cards_Refused_VariableField() begin Cards('x'); end;
}
