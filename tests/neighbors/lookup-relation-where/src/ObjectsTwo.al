table 51202 "LWN DrillDown"
{
    DrillDownPageId = "LWN DrillDown List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51202 "LWN DrillDown List"
{
    PageType = List;
    SourceTable = "LWN DrillDown";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
table 51203 "LWN HiddenColumn"
{
    LookupPageId = "LWN HiddenColumn List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51203 "LWN HiddenColumn List"
{
    PageType = List;
    SourceTable = "LWN HiddenColumn";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; Visible = false; }
            }
        }
    }
}
table 51204 "LWN SystemPart"
{
    LookupPageId = "LWN SystemPart List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51204 "LWN SystemPart List"
{
    PageType = List;
    SourceTable = "LWN SystemPart";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Links; Links) { ApplicationArea = All; Visible = false; }
        }
    }
}
table 51205 "LWN Caption"
{
    LookupPageId = "LWN Caption List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51205 "LWN Caption List"
{
    PageType = List;
    SourceTable = "LWN Caption";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    DataCaptionFields = "Parent Code";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
table 51206 "LWN Action"
{
    LookupPageId = "LWN Action List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51206 "LWN Action List"
{
    PageType = List;
    SourceTable = "LWN Action";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Navigation)
        {
            action(OpenIt)
            {
                ApplicationArea = All;
                RunObject = page "LWN Action List";
                RunPageLink = "Parent Code" = field("Parent Code");
            }
        }
    }
}
table 51240 "LWN Host Two"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Parent Code"; Code[10]) { }
        field(3; "Long Parent"; Code[20]) { }
        field(4; "By Long"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = field("Long Parent"));
        }
        field(5; "Long Const"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const('ABCDEFGHIJKL'));
        }
        field(6; "No Match"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const('ZZ'));
        }
        field(7; "Locked Field"; Code[10])
        {
            Editable = false;
            TableRelation = "LWN Child".Code where("Parent Code" = const('P2'));
        }
        field(8; "By Const"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const('P2'));
        }
        field(20; "By DrillDown"; Code[10])
        {
            TableRelation = "LWN DrillDown".Code where("Parent Code" = const('P2'));
        }
        field(21; "By HiddenColumn"; Code[10])
        {
            TableRelation = "LWN HiddenColumn".Code where("Parent Code" = const('P2'));
        }
        field(22; "By SystemPart"; Code[10])
        {
            TableRelation = "LWN SystemPart".Code where("Parent Code" = const('P2'));
        }
        field(23; "By Caption"; Code[10])
        {
            TableRelation = "LWN Caption".Code where("Parent Code" = const('P2'));
        }
        field(24; "By Action"; Code[10])
        {
            TableRelation = "LWN Action".Code where("Parent Code" = const('P2'));
        }
        field(30; Plain; Code[10]) { }
        field(44; "By Amp Const"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const('R&D'));
        }
        field(45; "By Changing Action"; Code[10])
        {
            TableRelation = "LWN ActFilter".Code where("Parent Code" = const('P2'));
        }
        field(46; "By Changing Current"; Code[10])
        {
            TableRelation = "LWN CurrFilter".Code where("Parent Code" = const('P2'));
        }
        field(47; "By Changing Record"; Code[10])
        {
            TableRelation = "LWN RecFilter".Code where("Parent Code" = const('P2'));
        }
        field(31; "By Parent"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = field("Parent Code"));
        }
        field(40; "By Parts"; Code[10])
        {
            TableRelation = "LWN Parts".Code where("Parent Code" = const('P2'));
        }
        field(41; "By ShownPart"; Code[10])
        {
            TableRelation = "LWN ShownPart".Code where("Parent Code" = const('P2'));
        }
        field(42; "By ShowCaption"; Code[10])
        {
            TableRelation = "LWN ShowCaption".Code where("Parent Code" = const('P2'));
        }
        field(43; "By ShownColumn"; Code[10])
        {
            TableRelation = "LWN ShownColumn".Code where("Parent Code" = const('P2'));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}
page 51225 "LWN Card Two"
{
    PageType = Card;
    SourceTable = "LWN Host Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByLong; Rec."By Long") { ApplicationArea = All; }
                field(CLongConst; Rec."Long Const") { ApplicationArea = All; }
                field(CNoMatch; Rec."No Match") { ApplicationArea = All; }
                field(CLockedField; Rec."Locked Field") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
                field(CNotEditable; Rec."Plain") { ApplicationArea = All; Editable = false; TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); }
                field(CByDrillDown; Rec."By DrillDown") { ApplicationArea = All; }
                field(CByHiddenColumn; Rec."By HiddenColumn") { ApplicationArea = All; }
                field(CBySystemPart; Rec."By SystemPart") { ApplicationArea = All; }
                field(CByCaption; Rec."By Caption") { ApplicationArea = All; }
                field(CByAction; Rec."By Action") { ApplicationArea = All; }
                field(CByParentLocked; Rec."By Parent") { ApplicationArea = All; Editable = false; }
                field(CByParts; Rec."By Parts") { ApplicationArea = All; }
                field(CByShownPart; Rec."By ShownPart") { ApplicationArea = All; }
                field(CByShowCaption; Rec."By ShowCaption") { ApplicationArea = All; }
                field(CByShownColumn; Rec."By ShownColumn") { ApplicationArea = All; }
                field(CByParent; Rec."By Parent") { ApplicationArea = All; }
                field(CByAmpConst; Rec."By Amp Const") { ApplicationArea = All; }
                field(CAmpConstControl; Rec."Plain") { ApplicationArea = All; TableRelation = "LWN Child".Code where("Parent Code" = const('R&D')); }
                field(CByChangingAction; Rec."By Changing Action") { ApplicationArea = All; }
                field(CByChangingCurrent; Rec."By Changing Current") { ApplicationArea = All; }
                field(CByChangingRecord; Rec."By Changing Record") { ApplicationArea = All; }
            }
        }
    }
}
page 51228 "LWN Card No Page Type"
{
    SourceTable = "LWN Host Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
            }
        }
    }
}
page 51226 "LWN Card Read Only"
{
    PageType = Card;
    SourceTable = "LWN Host Two";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
            }
        }
    }
}
page 51227 "LWN Card Disabled"
{
    PageType = Card;
    SourceTable = "LWN Host Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; Enabled = false; }
            }
        }
    }
}
table 51241 "LWN Parts"
{
    LookupPageId = "LWN Parts List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51241 "LWN Parts List"
{
    PageType = List;
    SourceTable = "LWN Parts";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('not invoked');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;
}
table 51242 "LWN ShownPart"
{
    LookupPageId = "LWN ShownPart List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51242 "LWN ShownPart List"
{
    PageType = List;
    SourceTable = "LWN ShownPart";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Links; Links) { ApplicationArea = All; }
        }
    }
}
table 51243 "LWN ShowCaption"
{
    LookupPageId = "LWN ShowCaption List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51243 "LWN ShowCaption List"
{
    PageType = List;
    SourceTable = "LWN ShowCaption";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                ShowCaption = false;
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}
table 51244 "LWN ShownColumn"
{
    LookupPageId = "LWN ShownColumn List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51244 "LWN ShownColumn List"
{
    PageType = List;
    SourceTable = "LWN ShownColumn";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; Visible = true; }
            }
        }
    }
}
page 51245 "LWN Dialog Locked"
{
    PageType = StandardDialog;
    SourceTable = "LWN Host Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByParentLocked; Rec."By Parent") { ApplicationArea = All; Editable = false; }
            }
        }
    }
}
table 51245 "LWN ActFilter"
{
    LookupPageId = "LWN ActFilter List";
    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
table 51246 "LWN CurrFilter"
{
    LookupPageId = "LWN CurrFilter List";
    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
table 51247 "LWN RecFilter"
{
    LookupPageId = "LWN RecFilter List";
    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}
page 51248 "LWN ActFilter List"
{
    PageType = List;
    SourceTable = "LWN ActFilter";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Widen)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.SetRange("Parent Code");
                end;
            }
        }
    }
}
page 51249 "LWN CurrFilter List"
{
    PageType = List;
    SourceTable = "LWN CurrFilter";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Rec.SetRange("Parent Code");
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}
page 51250 "LWN RecFilter List"
{
    PageType = List;
    SourceTable = "LWN RecFilter";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.SetRange("Code", 'B2');
    end;
}
page 51251 "LWN Card Temporary"
{
    PageType = Card;
    SourceTable = "LWN Host Two";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
            }
        }
    }
}
page 51252 "LWN Dialog Stored"
{
    PageType = StandardDialog;
    SourceTable = "LWN Host Two";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
            }
        }
    }
}
