namespace ALLanguage.IsolationProbe;

// The pages of the SaveValues cells of AL Runner PR 10477, fix round 1 (issue 10450): one page per cell group of
// SdSaveValuesKinds.Codeunit.al (codeunit "LT SD SV <group>") and SdSaveValuesKindsRequired.Codeunit.al
// (codeunit and page "LT SD SV <group> Req"). Every page has SaveValues = true and counts the OnValidate calls of
// its text field, so a restored value is told from a fresh one by the counter.
table 55812 "LT SD SV Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Txt; Text[30]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

enum 55812 "LT SD SV Enum"
{
    value(0; A) { }
    value(1; B) { }
    value(2; C) { }
}

page 55810 "LT SD SV Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    SaveValues = true;
    SourceTable = "LT SD SV Row";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Code; Rec."Code") { ApplicationArea = All; }
            }
        }
    }
}

page 55811 "LT SD SV Lines Var"
{
    PageType = ListPart;
    ApplicationArea = All;
    SaveValues = true;
    SourceTable = "LT SD SV Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(PC; PV) { ApplicationArea = All; }
            repeater(R)
            {
                field(Code; Rec."Code") { ApplicationArea = All; }
            }
        }
    }

    var
        PV: Text[30];
}

report 55812 "LT SD SV Report"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;

        layout
        {
            area(Content)
            {
                field(EC; EV) { ApplicationArea = All; }
            }
        }
    }

    var
        EV: Text[30];
}

page 55813 "LT SD SV Page Run"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55814 "LT SD SV List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55815 "LT SD SV List Req"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55816 "LT SD SV List Modal"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55817 "LT SD SV Worksheet"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55818 "LT SD SV Worksheet Req"
{
    PageType = Worksheet;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55819 "LT SD SV Navigate"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55820 "LT SD SV Navigate Req"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55821 "LT SD SV Navigate Modal"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55822 "LT SD SV Confirm Modal"
{
    PageType = ConfirmationDialog;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55823 "LT SD SV Document"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55824 "LT SD SV Document Req"
{
    PageType = Document;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55825 "LT SD SV ListPlus"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55826 "LT SD SV ListPlus Req"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55827 "LT SD SV Page Ext"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

pageextension 55827 "LT SD SV Page Ext Ext" extends "LT SD SV Page Ext"
{
    layout
    {
        addlast(Content)
        {
            field(XC; XV) { ApplicationArea = All; }
        }
    }

    var
        XV: Text[30];
}

page 55828 "LT SD SV Page Ext Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

pageextension 55828 "LT SD SV Page Ext Req Ext" extends "LT SD SV Page Ext Req"
{
    layout
    {
        addlast(Content)
        {
            field(XC; XV) { ApplicationArea = All; }
        }
    }

    var
        XV: Text[30];
}

page 55829 "LT SD SV Table Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55830 "LT SD SV Table Card Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55831 "LT SD SV Table Card Modal"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55832 "LT SD SV Table List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55833 "LT SD SV Table List Req"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55834 "LT SD SV Table List Modal"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55835 "LT SD SV Part Modal"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            part(Lines; "LT SD SV Lines") { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55836 "LT SD SV Part Var Modal"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            part(Lines; "LT SD SV Lines Var") { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55837 "LT SD SV Part"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            part(Lines; "LT SD SV Lines") { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55838 "LT SD SV Part Req"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            part(Lines; "LT SD SV Lines") { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55839 "LT SD SV Close"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55840 "LT SD SV Close Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55841 "LT SD SV Table Close"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55842 "LT SD SV Table Close Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55843 "LT SD SV Left Open"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55844 "LT SD SV Left Open Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55845 "LT SD SV OnRun Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55846 "LT SD SV Table OnRun Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;
    SourceTable = "LT SD SV Row";

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
}

page 55847 "LT SD SV Types"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            field(BoC; BoV) { ApplicationArea = All; }
            field(InC; InV) { ApplicationArea = All; }
            field(DeC; DeV) { ApplicationArea = All; }
            field(DaC; DaV) { ApplicationArea = All; }
            field(OpC; OpV) { ApplicationArea = All; }
            field(EnC; EnV) { ApplicationArea = All; }
            field(CoC; CoV) { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
        BoV: Boolean;
        InV: Integer;
        DeV: Decimal;
        DaV: Date;
        OpV: Option a,b,c;
        EnV: Enum "LT SD SV Enum";
        CoV: Code[10];
}

page 55848 "LT SD SV Types Req"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            field(BoC; BoV) { ApplicationArea = All; }
            field(InC; InV) { ApplicationArea = All; }
            field(DeC; DeV) { ApplicationArea = All; }
            field(DaC; DaV) { ApplicationArea = All; }
            field(OpC; OpV) { ApplicationArea = All; }
            field(EnC; EnV) { ApplicationArea = All; }
            field(CoC; CoV) { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
        BoV: Boolean;
        InV: Integer;
        DeV: Decimal;
        DaV: Date;
        OpV: Option a,b,c;
        EnV: Enum "LT SD SV Enum";
        CoV: Code[10];
}

page 55849 "LT SD SV Types Modal"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(EC; EV)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Cnt += 1;
                end;
            }
            field(CntC; Cnt)
            {
                ApplicationArea = All;
                Editable = false;
            }
            field(BoC; BoV) { ApplicationArea = All; }
            field(InC; InV) { ApplicationArea = All; }
            field(DeC; DeV) { ApplicationArea = All; }
            field(DaC; DaV) { ApplicationArea = All; }
            field(OpC; OpV) { ApplicationArea = All; }
            field(EnC; EnV) { ApplicationArea = All; }
            field(CoC; CoV) { ApplicationArea = All; }
        }
    }

    var
        EV: Text[30];
        Cnt: Integer;
        BoV: Boolean;
        InV: Integer;
        DeV: Decimal;
        DaV: Date;
        OpV: Option a,b,c;
        EnV: Enum "LT SD SV Enum";
        CoV: Code[10];
}
