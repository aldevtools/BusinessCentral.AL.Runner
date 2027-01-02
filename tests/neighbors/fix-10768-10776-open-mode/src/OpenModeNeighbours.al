// Neighbors of the open-mode rules (al-runner issues 10768 and 10776): shapes next to the ones the corpus probes pin. Each
// test writes what it saw into one line and compares it with `Expected`; the expected line is what BC 28.5 answers, but
// OpenEdit_ModOff_List_NewThenNext keeps main's answer (BC reads No twice there).
// Not a pin.
table 81736 "LT OMN Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 81737 "LT OMN InsOff Card"
{
    PageType = Card;
    SourceTable = "LT OMN Row";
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

page 81738 "LT OMN Part"
{
    PageType = ListPart;
    SourceTable = "LT OMN Row";
    ApplicationArea = All;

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

page 81739 "LT OMN RO Part Card"
{
    PageType = Card;
    SourceTable = "LT OMN Row";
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
            }
            part(Lines; "LT OMN Part") { }
        }
    }
}

page 81740 "LT OMN InsOff ModOff Card"
{
    PageType = Card;
    SourceTable = "LT OMN Row";
    InsertAllowed = false;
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
            }
        }
    }
}

page 81741 "LT OMN InsOff Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT OMN Row";
    InsertAllowed = false;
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

page 81742 "LT OMN InsOff ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT OMN Row";
    InsertAllowed = false;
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

page 81743 "LT OMN ModOff List"
{
    PageType = List;
    SourceTable = "LT OMN Row";
    ModifyAllowed = false;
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

page 81744 "LT OMN RO Ext Card"
{
    PageType = Card;
    SourceTable = "LT OMN Row";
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
            }
        }
    }
}

pageextension 81745 "LT OMN Ext Editable" extends "LT OMN RO Ext Card"
{
    Editable = true;
}

page 81746 "LT OMN Launch Card"
{
    PageType = Card;
    SourceTable = "LT OMN Row";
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
            action(CreateInsOff)
            {
                RunObject = page "LT OMN InsOff Card";
                RunPageMode = Create;
            }
            action(CreateInsOffLinked)
            {
                RunObject = page "LT OMN InsOff Card";
                RunPageLink = "No." = field("No.");
                RunPageMode = Create;
            }
        }
    }
}

codeunit 81747 "LT OMN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        HandlerSaw: Text;

    [Test]
    procedure Create_PageHandler_InsOffCard()
    var
        Launch: TestPage "LT OMN Launch Card";
    begin
        Seed();
        HandlerSaw := 'handler not run';
        Launch.OpenEdit();
        Launch.CreateInsOff.Invoke();
        Launch.Close();
        Check(HandlerSaw, Expected('Create_PageHandler_InsOffCard'));
    end;

    [PageHandler]
    procedure InsOffHandler(var P: TestPage "LT OMN InsOff Card")
    begin
        HandlerSaw := 'No=' + P."No.".Value() + ' editable=' + Format(P.Editable());
    end;

    [Test]
    procedure Create_RunPageLink_InsOffCard()
    var
        Launch: TestPage "LT OMN Launch Card";
        P: TestPage "LT OMN InsOff Card";
        Saw: Text;
    begin
        Seed();
        Launch.OpenEdit();
        P.Trap();
        Launch.CreateInsOffLinked.Invoke();
        Saw := 'No=' + P."No.".Value() + ' editable=' + Format(P.Editable());
        P.Close();
        Launch.Close();
        Check(Saw, Expected('Create_RunPageLink_InsOffCard'));
    end;

    [Test]
    procedure OpenNew_EditableFalse_WithPart()
    var
        P: TestPage "LT OMN RO Part Card";
        Saw: Text;
    begin
        Seed();
        P.OpenNew();
        Saw := 'No=' + P."No.".Value() + ' editable=' + Format(P.Editable());
        P.Close();
        Check(Saw, Expected('OpenNew_EditableFalse_WithPart'));
    end;

    [Test]
    procedure OpenNew_InsOffAndModOff_Card()
    var
        P: TestPage "LT OMN InsOff ModOff Card";
        Saw: Text;
    begin
        Seed();
        Saw := OpenNewCard(P);
        Check(Saw, Expected('OpenNew_InsOffAndModOff_Card'));
    end;

    [Test]
    procedure OpenNew_InsOff_Worksheet()
    var
        P: TestPage "LT OMN InsOff Worksheet";
        Saw: Text;
    begin
        Seed();
        Saw := OpenNewWorksheet(P);
        Check(Saw, Expected('OpenNew_InsOff_Worksheet'));
    end;

    [Test]
    procedure OpenNew_InsOff_ListPlus()
    var
        P: TestPage "LT OMN InsOff ListPlus";
        Saw: Text;
    begin
        Seed();
        Saw := OpenNewListPlus(P);
        Check(Saw, Expected('OpenNew_InsOff_ListPlus'));
    end;

    [Test]
    procedure OpenEdit_ModOff_List_NewThenNext()
    var
        P: TestPage "LT OMN ModOff List";
        Saw: Text;
    begin
        Seed();
        P.OpenEdit();
        P.New();
        Saw := 'No=' + P."No.".Value() + ' editable=' + Format(P."No.".Editable());
        P.Next();
        Saw += ' next=' + P."No.".Value() + ' editable=' + Format(P."No.".Editable());
        P.Close();
        Check(Saw, Expected('OpenEdit_ModOff_List_NewThenNext'));
    end;

    [Test]
    procedure OpenNew_ExtEditableTrueOverOwnFalse()
    var
        P: TestPage "LT OMN RO Ext Card";
        Saw: Text;
    begin
        Seed();
        P.OpenNew();
        Saw := 'No=' + P."No.".Value() + ' editable=' + Format(P.Editable());
        P.Close();
        Check(Saw, Expected('OpenNew_ExtEditableTrueOverOwnFalse'));
    end;

    local procedure OpenNewCard(var P: TestPage "LT OMN InsOff ModOff Card"): Text
    begin
        if not TryOpenNewCard(P) then
            exit('error: ' + GetLastErrorText());
        exit('No=' + P."No.".Value() + ' editable=' + Format(P.Editable()));
    end;

    [TryFunction]
    local procedure TryOpenNewCard(var P: TestPage "LT OMN InsOff ModOff Card")
    begin
        P.OpenNew();
    end;

    local procedure OpenNewWorksheet(var P: TestPage "LT OMN InsOff Worksheet"): Text
    begin
        if not TryOpenNewWorksheet(P) then
            exit('error: ' + GetLastErrorText());
        exit('No=' + P."No.".Value() + ' editable=' + Format(P.Editable()));
    end;

    [TryFunction]
    local procedure TryOpenNewWorksheet(var P: TestPage "LT OMN InsOff Worksheet")
    begin
        P.OpenNew();
    end;

    local procedure OpenNewListPlus(var P: TestPage "LT OMN InsOff ListPlus"): Text
    begin
        if not TryOpenNewListPlus(P) then
            exit('error: ' + GetLastErrorText());
        exit('No=' + P."No.".Value() + ' editable=' + Format(P.Editable()));
    end;

    [TryFunction]
    local procedure TryOpenNewListPlus(var P: TestPage "LT OMN InsOff ListPlus")
    begin
        P.OpenNew();
    end;

    local procedure Seed()
    var
        Row: Record "LT OMN Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row."No." := 'R2';
        Row.Name := 'Second';
        Row.Insert();
        Row.Init();
        Row."No." := 'R1';
        Row.Name := 'First';
        Row.Insert();
    end;

    local procedure Check(Saw: Text; Want: Text)
    begin
        if Saw <> Want then
            Error('saw [%1] expected [%2]', Saw, Want);
    end;

    local procedure Expected(Name: Text): Text
    begin
        // What main answers for each shape (al-runner main a9803251d, BC 29, --seed 1).
        case Name of
            'Create_PageHandler_InsOffCard':
                exit('handler not run');
            'Create_RunPageLink_InsOffCard':
                exit('No=R1 editable=Yes');
            'OpenNew_EditableFalse_WithPart':
                exit('No=R1 editable=No');
            'OpenNew_InsOffAndModOff_Card':
                exit('error: Sorry, the current permissions prevented the action. (Page 81740 LT OMN InsOff ModOff Card Insert: AL Language Coverage Tests)');
            'OpenNew_InsOff_Worksheet':
                exit('error: The view mode ''Create'' is not supported by the page ID ''81741''.');
            'OpenNew_InsOff_ListPlus':
                exit('error: Sorry, the current permissions prevented the action. (Page 81742 LT OMN InsOff ListPlus Insert: AL Language Coverage Tests)');
            'OpenEdit_ModOff_List_NewThenNext':
                exit('No= editable=Yes next= editable=Yes');
            'OpenNew_ExtEditableTrueOverOwnFalse':
                exit('No= editable=Yes');
        end;
        exit('?' + Name);
    end;
}
