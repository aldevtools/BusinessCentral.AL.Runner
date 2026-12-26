table 51200 "LWN Child"
{
    LookupPageId = "LWN Child List";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
        field(3; Kind; Integer) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}

page 51201 "LWN Child List"
{
    PageType = List;
    SourceTable = "LWN Child";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Parent Code"; Rec."Parent Code") { ApplicationArea = All; }
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}

table 51210 "LWN Child Filtering Open"
{
    LookupPageId = "LWN List Filtering Open";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
        field(3; Kind; Integer) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}

page 51211 "LWN List Filtering Open"
{
    PageType = List;
    SourceTable = "LWN Child Filtering Open";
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

    trigger OnOpenPage()
    begin
        Rec.SetRange("Code", 'B1');
    end;
}

table 51212 "LWN Child Editable"
{
    LookupPageId = "LWN List Editable";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
        field(3; Kind; Integer) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}

page 51213 "LWN List Editable"
{
    PageType = List;
    SourceTable = "LWN Child Editable";
    ApplicationArea = All;
    UsageCategory = None;
    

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

table 51214 "LWN Child Reading Rows"
{
    LookupPageId = "LWN List Reading Rows";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
        field(3; Kind; Integer) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}

page 51215 "LWN List Reading Rows"
{
    PageType = List;
    SourceTable = "LWN Child Reading Rows";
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

    trigger OnAfterGetRecord()
    begin
    end;
}

table 51216 "LWN Child Viewed"
{
    LookupPageId = "LWN List Viewed";

    fields
    {
        field(1; "Parent Code"; Code[10]) { }
        field(2; "Code"; Code[10]) { }
        field(3; Kind; Integer) { }
    }

    keys
    {
        key(PK; "Parent Code", "Code") { Clustered = true; }
    }
}

page 51217 "LWN List Viewed"
{
    PageType = List;
    SourceTable = "LWN Child Viewed";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    SourceTableView = where("Kind" = const(1));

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

table 51220 "LWN Host"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Parent Code"; Code[10]) { }
        field(30; "Number"; Integer) { }
        field(31; Plain; Code[10]) { }
        field(32; "Text Value"; Text[10]) { TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); }
        field(33; Validated; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = field("Parent Code"));

            trigger OnValidate()
            begin
                "Parent Code" := 'P1';
                "Number" += 1;
            end;
        }
        field(3; "By Field"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = field("Parent Code"));
        }
        field(4; "By Const"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const('P2'));
        }
        field(5; "By Filter"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = filter('P2' | ''));
        }
        field(6; "Two Conditions"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const('P2'), "Kind" = const(1));
        }
        field(7; "Const Other Type"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Kind" = const(1));
        }
        field(8; "Field Other Type"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Kind" = field("Number"));
        }
        field(9; "Filter Two Values"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = filter('P1' | 'P2'));
        }
        field(10; "Filter Range"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = filter('P1' .. 'P2'));
        }
        field(11; "Filter One Value"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = filter('P2'));
        }
        field(12; "Const Blank"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Parent Code" = const(''));
        }
        field(13; "Conditional"; Code[10])
        {
            TableRelation = if ("No." = const('H1')) "LWN Child".Code where("Parent Code" = const('P2')) else "LWN Child".Code;
        }
        field(14; "No Field Named"; Code[10])
        {
            TableRelation = "LWN Child" where("Parent Code" = const('P2'));
        }
        field(15; "Code Condition On Itself"; Code[10])
        {
            TableRelation = "LWN Child".Code where("Code" = const('B1'));
        }
        field(20; "Filtering Open"; Code[10])
        {
            TableRelation = "LWN Child Filtering Open".Code where("Parent Code" = const('P2'));
        }
        field(21; "Editable"; Code[10])
        {
            TableRelation = "LWN Child Editable".Code where("Parent Code" = const('P2'));
        }
        field(22; "Reading Rows"; Code[10])
        {
            TableRelation = "LWN Child Reading Rows".Code where("Parent Code" = const('P2'));
        }
        field(23; "Viewed"; Code[10])
        {
            TableRelation = "LWN Child Viewed".Code where("Parent Code" = const('P2'));
        }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 51221 "LWN Card"
{
    PageType = Card;
    SourceTable = "LWN Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Parent Code"; Rec."Parent Code") { ApplicationArea = All; }
                field("Number"; Rec."Number") { ApplicationArea = All; }
                field(CByField; Rec."By Field") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
                field(CByFilter; Rec."By Filter") { ApplicationArea = All; }
                field(CTwoConditions; Rec."Two Conditions") { ApplicationArea = All; }
                field(CConstOtherType; Rec."Const Other Type") { ApplicationArea = All; }
                field(CFieldOtherType; Rec."Field Other Type") { ApplicationArea = All; }
                field(CFilterTwoValues; Rec."Filter Two Values") { ApplicationArea = All; }
                field(CFilterRange; Rec."Filter Range") { ApplicationArea = All; }
                field(CFilterOneValue; Rec."Filter One Value") { ApplicationArea = All; }
                field(CConstBlank; Rec."Const Blank") { ApplicationArea = All; }
                field(CConditional; Rec."Conditional") { ApplicationArea = All; }
                field(CNoFieldNamed; Rec."No Field Named") { ApplicationArea = All; }
                field(CCodeConditionOnItself; Rec."Code Condition On Itself") { ApplicationArea = All; }
                field(CFilteringOpen; Rec."Filtering Open") { ApplicationArea = All; }
                field(CEditable; Rec."Editable") { ApplicationArea = All; }
                field(CReadingRows; Rec."Reading Rows") { ApplicationArea = All; }
                field(CViewed; Rec."Viewed") { ApplicationArea = All; }
                field(CTextValue; Rec."Text Value") { ApplicationArea = All; }
                field(CValidated; Rec."Validated") { ApplicationArea = All; }
                field(CtlLookupPageId; Rec.Plain) { ApplicationArea = All; TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); LookupPageId = "LWN Child List"; }
            }
        }
    }
}

page 51222 "LWN Host List"
{
    PageType = List;
    SourceTable = "LWN Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Parent Code"; Rec."Parent Code") { ApplicationArea = All; }
                field("Number"; Rec."Number") { ApplicationArea = All; }
                field(CByField; Rec."By Field") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
                field(CByFilter; Rec."By Filter") { ApplicationArea = All; }
                field(CTwoConditions; Rec."Two Conditions") { ApplicationArea = All; }
                field(CConstOtherType; Rec."Const Other Type") { ApplicationArea = All; }
                field(CFieldOtherType; Rec."Field Other Type") { ApplicationArea = All; }
                field(CFilterTwoValues; Rec."Filter Two Values") { ApplicationArea = All; }
                field(CFilterRange; Rec."Filter Range") { ApplicationArea = All; }
                field(CFilterOneValue; Rec."Filter One Value") { ApplicationArea = All; }
                field(CConstBlank; Rec."Const Blank") { ApplicationArea = All; }
                field(CConditional; Rec."Conditional") { ApplicationArea = All; }
                field(CNoFieldNamed; Rec."No Field Named") { ApplicationArea = All; }
                field(CCodeConditionOnItself; Rec."Code Condition On Itself") { ApplicationArea = All; }
                field(CFilteringOpen; Rec."Filtering Open") { ApplicationArea = All; }
                field(CEditable; Rec."Editable") { ApplicationArea = All; }
                field(CReadingRows; Rec."Reading Rows") { ApplicationArea = All; }
                field(CViewed; Rec."Viewed") { ApplicationArea = All; }
                field(CTextValue; Rec."Text Value") { ApplicationArea = All; }
                field(CValidated; Rec."Validated") { ApplicationArea = All; }
                field(CtlLookupPageId; Rec.Plain) { ApplicationArea = All; TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); LookupPageId = "LWN Child List"; }
            }
        }
    }
}

page 51223 "LWN Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LWN Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field("Parent Code"; Rec."Parent Code") { ApplicationArea = All; }
                field("Number"; Rec."Number") { ApplicationArea = All; }
                field(CByField; Rec."By Field") { ApplicationArea = All; }
                field(CByConst; Rec."By Const") { ApplicationArea = All; }
                field(CByFilter; Rec."By Filter") { ApplicationArea = All; }
                field(CTwoConditions; Rec."Two Conditions") { ApplicationArea = All; }
                field(CConstOtherType; Rec."Const Other Type") { ApplicationArea = All; }
                field(CFieldOtherType; Rec."Field Other Type") { ApplicationArea = All; }
                field(CFilterTwoValues; Rec."Filter Two Values") { ApplicationArea = All; }
                field(CFilterRange; Rec."Filter Range") { ApplicationArea = All; }
                field(CFilterOneValue; Rec."Filter One Value") { ApplicationArea = All; }
                field(CConstBlank; Rec."Const Blank") { ApplicationArea = All; }
                field(CConditional; Rec."Conditional") { ApplicationArea = All; }
                field(CNoFieldNamed; Rec."No Field Named") { ApplicationArea = All; }
                field(CCodeConditionOnItself; Rec."Code Condition On Itself") { ApplicationArea = All; }
                field(CFilteringOpen; Rec."Filtering Open") { ApplicationArea = All; }
                field(CEditable; Rec."Editable") { ApplicationArea = All; }
                field(CReadingRows; Rec."Reading Rows") { ApplicationArea = All; }
                field(CViewed; Rec."Viewed") { ApplicationArea = All; }
                field(CTextValue; Rec."Text Value") { ApplicationArea = All; }
                field(CValidated; Rec."Validated") { ApplicationArea = All; }
                field(CtlLookupPageId; Rec.Plain) { ApplicationArea = All; TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); LookupPageId = "LWN Child List"; }
            }
        }
    }
}

page 51224 "LWN Variables"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(VarByConst; ConstVar) { ApplicationArea = All; TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); }
                field(VarPlain; PlainVar) { ApplicationArea = All; TableRelation = "LWN Child".Code; }
                field(VarText; TextVar) { ApplicationArea = All; TableRelation = "LWN Child".Code where("Parent Code" = const('P2')); }
            }
        }
    }

    var
        ConstVar: Code[10];
        PlainVar: Code[10];
        TextVar: Text[10];
}
