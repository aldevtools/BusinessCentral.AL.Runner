table 50100 "NB SVD Project"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Code"; Code[20]) { } field(2; Name; Text[30]) { } field(3; Active; Boolean) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "NB SVD Num"
{
    DataClassification = SystemMetadata;
    fields { field(1; "Code"; Code[10]) { SQLDataType = Integer; } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50102 "NB SVD CapML"
{
    DataClassification = SystemMetadata;
    CaptionML = ENU = 'Book ML';
    fields { field(1; "Code"; Code[10]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 50101 "NB SVD Confirm"
{
    PageType = ConfirmationDialog;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project";
                trigger OnValidate() begin Validated += 1; end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project"."Code";
                
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project" where(Active = const(true));
                
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project".Name;
                
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Num";
                
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD CapML";
                
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;
}

page 50102 "NB SVD Standard"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project";
                trigger OnValidate() begin Validated += 1; end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project"."Code";
                
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project" where(Active = const(true));
                
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project".Name;
                
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Num";
                
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD CapML";
                
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;
}

page 50103 "NB SVD Navigate"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project";
                trigger OnValidate() begin Validated += 1; end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project"."Code";
                
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project" where(Active = const(true));
                
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project".Name;
                
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Num";
                
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD CapML";
                
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;
}

page 50104 "NB SVD Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SaveValues = true;

    layout
    {
        area(Content)
        {
            field(ProjectCtl; ProjectFilter)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project";
                trigger OnValidate() begin Validated += 1; end;
            }
            field(KeyCtl; KeyText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project"."Code";
                
            }
            field(FiltCtl; FiltText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project" where(Active = const(true));
                
            }
            field(NameCtl; NameText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Project".Name;
                
            }
            field(SqlCtl; SqlText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD Num";
                
            }
            field(CapCtl; CapText)
            {
                ApplicationArea = All;
                TableRelation = "NB SVD CapML";
                
            }
            field(ValidatedCtl; Validated) { ApplicationArea = All; Editable = false; }
        }
    }

    var
        ProjectFilter: Text[1024];
        KeyText: Text[1024];
        FiltText: Text[1024];
        NameText: Text[1024];
        SqlText: Text[1024];
        CapText: Text[1024];
        Validated: Integer;

    procedure ReadBack(): Text
    begin
        exit(ProjectFilter);
    end;
}
