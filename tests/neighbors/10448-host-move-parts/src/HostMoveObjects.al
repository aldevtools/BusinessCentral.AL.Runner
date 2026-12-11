table 62600 "NB HM Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            DataClassification = SystemMetadata;
        }
        field(2; "Code"; Code[20])
        {
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}

table 62601 "NB HM Child"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            DataClassification = SystemMetadata;
        }
        field(2; "Parent Entry No."; Integer)
        {
            DataClassification = SystemMetadata;
        }
        field(3; "Code"; Code[20])
        {
            DataClassification = SystemMetadata;
        }
        field(4; "Amount"; Decimal)
        {
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}

// The host table with a field that runs code on its OnValidate, for the SetValue neighbor on the new row.
table 62656 "NB HM Note Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Code"; Code[20]) { }
        field(3; Note; Text[50])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB HM Log";
            begin
                Log.Add('P.Note');
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 62602 "NB HM Free"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 62603 "NB HM Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Reset()
    begin
        Entries := '';
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

codeunit 62604 "NB HM Info Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"NB HM Info Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure InfoPartOnAfterGetCurrRecord()
    var
        Log: Codeunit "NB HM Log";
    begin
        Log.Add('S.Sub');
    end;
}

codeunit 62605 "NB HM Data"
{
    // ParentCount rows of the host table, ChildCount linked rows each (10 * parent + 1, ...), two unlinked rows.
    procedure Seed(ParentCount: Integer; ChildCount: Integer)
    var
        Parent: Record "NB HM Parent";
        Child: Record "NB HM Child";
        Free: Record "NB HM Free";
        Log: Codeunit "NB HM Log";
        I: Integer;
        J: Integer;
    begin
        Parent.DeleteAll();
        Child.DeleteAll();
        Free.DeleteAll();
        Log.Reset();
        for I := 1 to ParentCount do begin
            Parent.Init();
            Parent."Entry No." := I;
            Parent."Code" := 'P' + Format(I);
            Parent.Insert();
            for J := 1 to ChildCount do begin
                Child.Init();
                Child."Entry No." := 10 * I + J;
                Child."Parent Entry No." := I;
                Child."Code" := 'C' + Format(10 * I + J);
                Child.Insert();
            end;
        end;
        for I := 1 to 2 do begin
            Free.Init();
            Free."Entry No." := I;
            Free.Insert();
        end;
    end;

    procedure SeedCodedParents()
    var
        Ins: Record "NB HM Ins Parent";
        Ext: Record "NB HM Ext Parent";
        AutoInc: Record "NB HM AutoInc Parent";
        InitV: Record "NB HM InitV Parent";
        NotBlank: Record "NB HM NotBlank Parent";
        I: Integer;
    begin
        Ins.DeleteAll();
        Ext.DeleteAll();
        AutoInc.DeleteAll();
        InitV.DeleteAll();
        NotBlank.DeleteAll();
        for I := 1 to 3 do begin
            Ins.Init();
            Ins."Entry No." := I;
            Ins.Insert();
            Ext.Init();
            Ext."Entry No." := I;
            Ext.Insert();
            AutoInc.Init();
            AutoInc."Entry No." := I;
            AutoInc.Insert();
            InitV.Init();
            InitV."Entry No." := I;
            InitV.Insert();
            NotBlank.Init();
            NotBlank."Entry No." := I;
            NotBlank.Insert();
        end;
    end;

    procedure SeedNoteParents()
    var
        Note: Record "NB HM Note Parent";
        I: Integer;
    begin
        Note.DeleteAll();
        for I := 1 to 3 do begin
            Note.Init();
            Note."Entry No." := I;
            Note."Code" := 'P' + Format(I);
            Note.Insert();
        end;
    end;

    procedure EmptyParent(ParentNo: Integer)
    var
        Child: Record "NB HM Child";
    begin
        Child.SetRange("Parent Entry No.", ParentNo);
        Child.DeleteAll();
    end;
}

page 62606 "NB HM Info Part"
{
    PageType = CardPart;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(InfoText; InfoText)
            {
                ApplicationArea = All;
                Caption = 'Info Text';
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('S.AGR');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('S.AGCR');
    end;

    var
        Log: Codeunit "NB HM Log";
        InfoText: Text;
}

page 62607 "NB HM Linked Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Child";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ChildCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62608 "NB HM Free Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Free";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(FreeNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('U.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('U.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62609 "NB HM Find Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Free";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F.Find');
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('F.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('F.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62610 "NB HM Const Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Child";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('C.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62611 "NB HM Desc Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Child";
    Editable = false;
    SourceTableView = order(descending);

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('D.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('D.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62620 "NB HM List Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Upd)
            {
                ApplicationArea = All;
                Caption = 'Update';

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62621 "NB HM Card Host"
{
    PageType = Card;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Upd)
            {
                ApplicationArea = All;
                Caption = 'Update';

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62622 "NB HM Doc Host"
{
    PageType = Document;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62623 "NB HM Wks Host"
{
    PageType = Worksheet;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62624 "NB HM List Hidden Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                Visible = ShowLinked;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnInit()
    begin
        ShowLinked := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
        ShowLinked: Boolean;
}

page 62625 "NB HM List Find Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Find; "NB HM Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62626 "NB HM Wks Find Host"
{
    PageType = Worksheet;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Find; "NB HM Find Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62627 "NB HM List Const Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Const; "NB HM Const Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = const(1);
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62628 "NB HM List Desc Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Desc; "NB HM Desc Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62612 "NB HM Temp Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Free";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."Entry No." := 7;
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('T.AGR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62629 "NB HM Wks Temp Host"
{
    PageType = Worksheet;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Temp; "NB HM Temp Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62630 "NB HM Card Const Host"
{
    PageType = Card;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Const; "NB HM Const Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = const(1);
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62631 "NB HM Card Desc Host"
{
    PageType = Card;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Desc; "NB HM Desc Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62632 "NB HM List OpenPage Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('H.Open');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62633 "NB HM List EditPart Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Edit Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62634 "NB HM List Note Host"
{
    PageType = List;
    SourceTable = "NB HM Note Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
                field(ParentNote; Rec.Note) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62613 "NB HM Edit Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Child";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

table 62614 "NB HM Ins Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Code"; Code[20]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NB HM Log";
    begin
        Log.Add('T.Ins');
    end;
}

table 62615 "NB HM Ext Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Code"; Code[20]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

tableextension 62616 "NB HM Ext Parent Ext" extends "NB HM Ext Parent"
{
    fields
    {
        field(62600; Extra; Text[20]) { DataClassification = SystemMetadata; }
    }
}

page 62635 "NB HM Ins Card"
{
    PageType = Card;
    SourceTable = "NB HM Ins Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62636 "NB HM Ins ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB HM Ins Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62637 "NB HM Ins List"
{
    PageType = List;
    SourceTable = "NB HM Ins Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62638 "NB HM Ext Card"
{
    PageType = Card;
    SourceTable = "NB HM Ext Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62639 "NB HM Ext ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB HM Ext Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62646 "NB HM Ext List"
{
    PageType = List;
    SourceTable = "NB HM Ext Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62649 "NB HM Wks RO Rows Host"
{
    PageType = Worksheet;
    SourceTable = "NB HM Parent";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = false;
                field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
                field(ParentCode; Rec."Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62650 "NB HM Ins Doc"
{
    PageType = Document;
    SourceTable = "NB HM Ins Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62651 "NB HM Ext Doc"
{
    PageType = Document;
    SourceTable = "NB HM Ext Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

table 62617 "NB HM AutoInc Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Code"; Code[20]) {  }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 62618 "NB HM InitV Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) {  }
        field(2; "Code"; Code[20]) { InitValue = 'NEW'; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 62619 "NB HM NotBlank Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { NotBlank = true; }
        field(2; "Code"; Code[20]) {  }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

page 62652 "NB HM AutoInc Card"
{
    PageType = Card;
    SourceTable = "NB HM AutoInc Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62653 "NB HM InitV Card"
{
    PageType = Card;
    SourceTable = "NB HM InitV Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

page 62654 "NB HM NotBlank Card"
{
    PageType = Card;
    SourceTable = "NB HM NotBlank Parent";

    layout
    {
        area(Content)
        {
            field(ParentNo; Rec."Entry No.") { ApplicationArea = All; }
            field(ParentCode; Rec."Code") { ApplicationArea = All; }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

// The cells' ListPlus host (FirstStayPartsPages.al:329).
page 62657 "NB HM ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

// A copy of the linked part with a subscriber of its own, on a copy of the Card host.
page 62658 "NB HM Sub Linked Part"
{
    PageType = ListPart;
    SourceTable = "NB HM Child";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ChildNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ChildCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

codeunit 62659 "NB HM Sub Linked Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"NB HM Sub Linked Part", 'OnNewRecordEvent', '', false, false)]
    local procedure LinkedOnNewRecord()
    var
        Log: Codeunit "NB HM Log";
    begin
        Log.Add('L.New');
    end;
}

page 62660 "NB HM Sub Card"
{
    PageType = Card;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
            part(Linked; "NB HM Sub Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Upd)
            {
                ApplicationArea = All;
                Caption = 'Update';

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
    end;

    var
        Log: Codeunit "NB HM Log";
}

// A copy of the List host whose OnAfterGetCurrRecord also refreshes the linked part.
page 62661 "NB HM Refresh List Host"
{
    PageType = List;
    SourceTable = "NB HM Parent";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ParentNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                }
                field(ParentCode; Rec."Code")
                {
                    ApplicationArea = All;
                }
            }
        }
        area(FactBoxes)
        {
            part(Info; "NB HM Info Part")
            {
                ApplicationArea = All;
            }
            part(Linked; "NB HM Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Parent Entry No." = field("Entry No.");
            }
            part(Free; "NB HM Free Part")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Upd)
            {
                ApplicationArea = All;
                Caption = 'Update';

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR' + Format(Rec."Entry No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR' + Format(Rec."Entry No."));
        CurrPage.Linked.Page.Update(false);
    end;

    var
        Log: Codeunit "NB HM Log";
}
