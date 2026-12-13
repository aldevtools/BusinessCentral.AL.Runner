// Neighbors of al-runner issue 10768: TestPage.OpenNew of a page that says Editable = false, InsertAllowed = false or
// ModifyAllowed = false. Each test changes one fact of the served cells (corpus PRs 2208 and 2212): the page type, the source,
// a part, two extensions, the route (RunPageMode = Create, New() after another open), and reads "No.", Editable() and Next().

table 81800 "NB ONP Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 81802 "NB ONP RoCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81803 "NB ONP RoDoc"
{
    PageType = Document;
    SourceTable = "NB ONP Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81804 "NB ONP RoList"
{
    PageType = List;
    SourceTable = "NB ONP Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81805 "NB ONP RoViewList"
{
    PageType = List;
    SourceTable = "NB ONP Row";
    Editable = false;
    SourceTableView = sorting("No.") order(descending);
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81806 "NB ONP RoListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB ONP Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81807 "NB ONP RoListPart"
{
    PageType = ListPart;
    SourceTable = "NB ONP Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81808 "NB ONP TwoExtCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";

    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81809 "NB ONP ExtRoCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";

    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81810 "NB ONP InsOffCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81811 "NB ONP InsOffTempCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    InsertAllowed = false;
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81812 "NB ONP InsOffViewCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    InsertAllowed = false;
    SourceTableView = sorting("No.") order(descending);
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81813 "NB ONP InsOffPartCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
            part(Lines; "NB ONP Part") { }
        }
    }
}

page 81814 "NB ONP InsOffListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB ONP Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81815 "NB ONP ModOffCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    ModifyAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81816 "NB ONP ModOffList"
{
    PageType = List;
    SourceTable = "NB ONP Row";
    ModifyAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81817 "NB ONP ModOffDoc"
{
    PageType = Document;
    SourceTable = "NB ONP Row";
    ModifyAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81818 "NB ONP ModOffTempCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    ModifyAllowed = false;
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81819 "NB ONP RoArrayCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Cell1; Cells[1]) { }
            }
        }
    }
    var
        Cells: array[2] of Decimal;

}

page 81820 "NB ONP RoInsOffCard"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    Editable = false;
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 81830 "NB ONP Part"
{
    PageType = ListPart;
    SourceTable = "NB ONP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
            }
        }
    }
}

page 81831 "NB ONP Launch"
{
    PageType = Card;
    SourceTable = "NB ONP Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CreateRo) { RunObject = page "NB ONP RoCard"; RunPageMode = Create; }
            action(CreateInsOff) { RunObject = page "NB ONP InsOffCard"; RunPageMode = Create; }
            action(CreateModOff) { RunObject = page "NB ONP ModOffCard"; RunPageMode = Create; }
        }
    }
}

pageextension 81840 "NB ONP Ext A" extends "NB ONP TwoExtCard"
{
    Editable = false;
}

pageextension 81841 "NB ONP Ext B" extends "NB ONP TwoExtCard"
{
    Editable = false;
}

pageextension 81842 "NB ONP Ext Ro" extends "NB ONP ExtRoCard"
{
    Editable = false;
}

codeunit 81850 "NB ONP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

        [Test]
        procedure RoCard_OpenNew()
        var
            P: TestPage "NB ONP RoCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoCard_OpenNew');
        end;
    
        [Test]
        procedure RoDoc_OpenNew()
        var
            P: TestPage "NB ONP RoDoc";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoDoc(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoDoc_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoDoc_OpenNew');
        end;
    
        [Test]
        procedure RoList_OpenNew()
        var
            P: TestPage "NB ONP RoList";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoList(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoList_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoList_OpenNew');
        end;
    
        [Test]
        procedure RoViewList_OpenNew()
        var
            P: TestPage "NB ONP RoViewList";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoViewList(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoViewList_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoViewList_OpenNew');
        end;
    
        [Test]
        procedure RoListPlus_OpenNew()
        var
            P: TestPage "NB ONP RoListPlus";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoListPlus(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoListPlus_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoListPlus_OpenNew');
        end;
    
        [Test]
        procedure RoListPart_OpenNew()
        var
            P: TestPage "NB ONP RoListPart";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoListPart(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoListPart_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoListPart_OpenNew');
        end;
    
        [Test]
        procedure TwoExtCard_OpenNew()
        var
            P: TestPage "NB ONP TwoExtCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenTwoExtCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'TwoExtCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'TwoExtCard_OpenNew');
        end;
    
        [Test]
        procedure ExtRoCard_OpenNew()
        var
            P: TestPage "NB ONP ExtRoCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenExtRoCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ExtRoCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'ExtRoCard_OpenNew');
        end;
    
        [Test]
        procedure RoInsOffCard_OpenNew()
        var
            P: TestPage "NB ONP RoInsOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoInsOffCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoInsOffCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'RoInsOffCard_OpenNew');
        end;
    
        [Test]
        procedure RoCard_OpenNew_SetValue()
        var
            P: TestPage "NB ONP RoCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoCard_OpenNew_SetValue');
            exit;
        end;
        P.Name.SetValue('Typed');
        P.Close();
        Got += '|rows=' + Format(Row.Count());
        Done(Got, 'RoCard_OpenNew_SetValue');
        end;
    
        [Test]
        procedure RoCard_OpenEdit_New()
        var
            P: TestPage "NB ONP RoCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoCard(P, 'OpenEdit') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoCard_OpenEdit_New');
            exit;
        end;
        P.New();
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'RoCard_OpenEdit_New');
        end;
    
        [Test]
        procedure InsOffCard_OpenNew()
        var
            P: TestPage "NB ONP InsOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenInsOffCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'InsOffCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'InsOffCard_OpenNew');
        end;
    
        [Test]
        procedure InsOffTempCard_OpenNew()
        var
            P: TestPage "NB ONP InsOffTempCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenInsOffTempCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'InsOffTempCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'InsOffTempCard_OpenNew');
        end;
    
        [Test]
        procedure InsOffViewCard_OpenNew()
        var
            P: TestPage "NB ONP InsOffViewCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenInsOffViewCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'InsOffViewCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'InsOffViewCard_OpenNew');
        end;
    
        [Test]
        procedure InsOffPartCard_OpenNew()
        var
            P: TestPage "NB ONP InsOffPartCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenInsOffPartCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'InsOffPartCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'InsOffPartCard_OpenNew');
        end;
    
        [Test]
        procedure InsOffListPlus_OpenNew()
        var
            P: TestPage "NB ONP InsOffListPlus";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenInsOffListPlus(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'InsOffListPlus_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Got += '|next=' + Format(P.Next());
        Got += '|No=' + P."No.".Value();
        Done(Got, 'InsOffListPlus_OpenNew');
        end;
    
        [Test]
        procedure InsOffCard_OpenEdit_New()
        var
            P: TestPage "NB ONP InsOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenInsOffCard(P, 'OpenEdit') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'InsOffCard_OpenEdit_New');
            exit;
        end;
        asserterror P.New();
        Got += '|new=' + GetLastErrorText();
        Done(Got, 'InsOffCard_OpenEdit_New');
        end;
    
        [Test]
        procedure InsOffCard_RunPageModeCreate()
        var
            Launch: TestPage "NB ONP Launch";
        P: TestPage "NB ONP InsOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        Launch.OpenEdit();
        P.Trap();
        Launch.CreateInsOff.Invoke();
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'InsOffCard_RunPageModeCreate');
        end;
    
        [Test]
        procedure RoCard_RunPageModeCreate()
        var
            Launch: TestPage "NB ONP Launch";
        P: TestPage "NB ONP RoCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        Launch.OpenEdit();
        P.Trap();
        Launch.CreateRo.Invoke();
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'RoCard_RunPageModeCreate');
        end;
    
        [Test]
        procedure ModOffCard_OpenNew()
        var
            P: TestPage "NB ONP ModOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffCard_OpenNew');
        end;
    
        [Test]
        procedure ModOffList_OpenNew()
        var
            P: TestPage "NB ONP ModOffList";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffList(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffList_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffList_OpenNew');
        end;
    
        [Test]
        procedure ModOffDoc_OpenNew()
        var
            P: TestPage "NB ONP ModOffDoc";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffDoc(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffDoc_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffDoc_OpenNew');
        end;
    
        [Test]
        procedure ModOffCard_OpenEdit_New()
        var
            P: TestPage "NB ONP ModOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffCard(P, 'OpenEdit') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffCard_OpenEdit_New');
            exit;
        end;
        P.New();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffCard_OpenEdit_New');
        end;
    
        [Test]
        procedure ModOffDoc_OpenEdit_New()
        var
            P: TestPage "NB ONP ModOffDoc";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffDoc(P, 'OpenEdit') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffDoc_OpenEdit_New');
            exit;
        end;
        P.New();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffDoc_OpenEdit_New');
        end;
    
        [Test]
        procedure ModOffList_OpenEdit_New()
        var
            P: TestPage "NB ONP ModOffList";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffList(P, 'OpenEdit') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffList_OpenEdit_New');
            exit;
        end;
        P.New();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffList_OpenEdit_New');
        end;
    
        [Test]
        procedure ModOffCard_OpenNew_Key_New()
        var
            P: TestPage "NB ONP ModOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffCard_OpenNew_Key_New');
            exit;
        end;
        P."No.".SetValue('R9');
        P.New();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffCard_OpenNew_Key_New');
        end;
    
        [Test]
        procedure ModOffCard_OpenNew_Next_Back()
        var
            P: TestPage "NB ONP ModOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffCard_OpenNew_Next_Back');
            exit;
        end;
        Got += '|next=' + Format(P.Next());
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffCard_OpenNew_Next_Back');
        end;
    
        [Test]
        procedure ModOffTempCard_OpenNew()
        var
            P: TestPage "NB ONP ModOffTempCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenModOffTempCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'ModOffTempCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffTempCard_OpenNew');
        end;
    
        [Test]
        procedure ModOffCard_RunPageModeCreate()
        var
            Launch: TestPage "NB ONP Launch";
        P: TestPage "NB ONP ModOffCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        Launch.OpenEdit();
        P.Trap();
        Launch.CreateModOff.Invoke();
        Got += '|No=' + P."No.".Value();
        Got += '|NoEditable=' + Format(P."No.".Editable());
        Done(Got, 'ModOffCard_RunPageModeCreate');
        end;
    
        local procedure Seed()
        var
            Row: Record "NB ONP Row";
        begin
            Row.DeleteAll();
            Row."No." := 'R2';
            Row.Name := 'Second';
            Row.Insert();
            Row."No." := 'R1';
            Row.Name := 'First';
            Row.Insert();
        end;
    
        local procedure Done(Got: Text; Test: Text)
        var
            Want: Text;
        begin
            case Test of
                'RoCard_OpenNew':
                Want := '|No=R1|NoEditable=No|next=Yes|No=R2';
            'RoDoc_OpenNew':
                Want := '|No=R1|NoEditable=No|next=Yes|No=R2';
            'RoList_OpenNew':
                Want := '|No=R1|NoEditable=No|next=Yes|No=R2';
            'RoViewList_OpenNew':
                Want := '|No=R2|NoEditable=No|next=Yes|No=R1';
            'RoListPlus_OpenNew':
                Want := '|No=|NoEditable=No|next=Yes|No=R1';
            'RoListPart_OpenNew':
                Want := '|No=|NoEditable=No|next=No|No=';
            'TwoExtCard_OpenNew':
                Want := '|No=|NoEditable=Yes|next=Yes|No=R1';
            'ExtRoCard_OpenNew':
                Want := '|No=R1|NoEditable=No|next=Yes|No=R2';
            'RoInsOffCard_OpenNew':
                Want := '|No=R1|NoEditable=No|next=Yes|No=R2';
            'RoCard_OpenNew_SetValue':
                Want := '|rows=2';
            'RoCard_OpenEdit_New':
                Want := '|No=|NoEditable=No';
            'InsOffCard_OpenNew':
                Want := 'open=Sorry, the current permissions prevented the action. (Page 81810 NB ONP InsOffCard Insert: Neighbors OpenNew of read-only pages)';
            'InsOffTempCard_OpenNew':
                Want := '|No=|NoEditable=Yes|next=No|No=';
            'InsOffViewCard_OpenNew':
                Want := '|No=|NoEditable=Yes|next=No|No=';
            'InsOffPartCard_OpenNew':
                Want := '|No=|NoEditable=Yes|next=Yes|No=R1';
            'InsOffListPlus_OpenNew':
                Want := '|No=|NoEditable=Yes|next=Yes|No=R1';
            'InsOffCard_RunPageModeCreate':
                Want := '|No=|NoEditable=Yes';
            'RoCard_RunPageModeCreate':
                Want := '|No=|NoEditable=No';
            'ModOffCard_OpenNew':
                Want := '|No=|NoEditable=No';
            'ModOffList_OpenNew':
                Want := '|No=|NoEditable=No';
            'ModOffDoc_OpenNew':
                Want := '|No=|NoEditable=No';
            'ModOffCard_OpenEdit_New':
                Want := '|NoEditable=No';
            'ModOffDoc_OpenEdit_New':
                Want := '|NoEditable=Yes';
            'ModOffList_OpenEdit_New':
                Want := '|NoEditable=Yes';
            'ModOffCard_OpenNew_Key_New':
                Want := '|NoEditable=Yes';
            'ModOffCard_OpenNew_Next_Back':
                Want := '|next=Yes|NoEditable=No';
            'ModOffTempCard_OpenNew':
                Want := '|No=|NoEditable=Yes';
            'ModOffCard_RunPageModeCreate':
                Want := '|No=|NoEditable=Yes';
            'InsOffCard_OpenEdit_New':
                Want := '|new=New method failed because Insert is not allowed. Page = NB ONP InsOffCard, Id = 81810.';
            end;
            if Got <> Want then
                Error('%1: got %2, expected %3', Test, Got, Want);
        end;
    
        [TryFunction]
        local procedure TryOpenExtRoCard(var P: TestPage "NB ONP ExtRoCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenInsOffCard(var P: TestPage "NB ONP InsOffCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenInsOffListPlus(var P: TestPage "NB ONP InsOffListPlus"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenInsOffPartCard(var P: TestPage "NB ONP InsOffPartCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenInsOffTempCard(var P: TestPage "NB ONP InsOffTempCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenInsOffViewCard(var P: TestPage "NB ONP InsOffViewCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenModOffCard(var P: TestPage "NB ONP ModOffCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenModOffDoc(var P: TestPage "NB ONP ModOffDoc"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenModOffList(var P: TestPage "NB ONP ModOffList"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenModOffTempCard(var P: TestPage "NB ONP ModOffTempCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoCard(var P: TestPage "NB ONP RoCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoDoc(var P: TestPage "NB ONP RoDoc"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoInsOffCard(var P: TestPage "NB ONP RoInsOffCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoList(var P: TestPage "NB ONP RoList"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoListPart(var P: TestPage "NB ONP RoListPart"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoListPlus(var P: TestPage "NB ONP RoListPlus"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenRoViewList(var P: TestPage "NB ONP RoViewList"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    
        [TryFunction]
        local procedure TryOpenTwoExtCard(var P: TestPage "NB ONP TwoExtCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    }

codeunit 81851 "NB ONP Array Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

        [Test]
        procedure RoArrayCard_OpenNew()
        var
            P: TestPage "NB ONP RoArrayCard";
        Row: Record "NB ONP Row";
        Got: Text;
        begin
            Seed();
        if not TryOpenRoArrayCard(P, 'OpenNew') then begin
            Got := 'open=' + GetLastErrorText();
            Done(Got, 'RoArrayCard_OpenNew');
            exit;
        end;
        Got += '|No=' + P."No.".Value();
        Got += '|CellEditable=' + Format(P.Cell1.Editable());
        Done(Got, 'RoArrayCard_OpenNew');
        end;
    
        local procedure Seed()
        var
            Row: Record "NB ONP Row";
        begin
            Row.DeleteAll();
            Row."No." := 'R2';
            Row.Name := 'Second';
            Row.Insert();
            Row."No." := 'R1';
            Row.Name := 'First';
            Row.Insert();
        end;
    
        local procedure Done(Got: Text; Test: Text)
        var
            Want: Text;
        begin
            case Test of
                'RoArrayCard_OpenNew':
                Want := '|No=R1|CellEditable=No';
            end;
            if Got <> Want then
                Error('%1: got %2, expected %3', Test, Got, Want);
        end;
    
        [TryFunction]
        local procedure TryOpenRoArrayCard(var P: TestPage "NB ONP RoArrayCard"; How: Text)
        begin
            case How of
                'OpenNew':
                    P.OpenNew();
                'OpenEdit':
                    P.OpenEdit();
            end;
        end;
    }
