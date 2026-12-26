
table 95500 "LT TFF Parent"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; LookupAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = lookup("LT TFF Child".Amount where(ParentId = field(Id)));
        }
        field(3; HasChild; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("LT TFF Child" where(ParentId = field(Id)));
        }
        field(4; SumAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LT TFF Child".Amount where(ParentId = field(Id)));
        }
        field(5; CountChild; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("LT TFF Child" where(ParentId = field(Id)));
        }
        field(6; AvgAmount; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = average("LT TFF Child".Amount where(ParentId = field(Id)));
        }
        field(7; MinAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = min("LT TFF Child".Amount where(ParentId = field(Id)));
        }
        field(8; MaxAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = max("LT TFF Child".Amount where(ParentId = field(Id)));
        }
        // The condition is itself a FlowField of the CalcFormula table's row, over a third table.
        field(9; SumWithGrand; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LT TFF Child".Amount where(ParentId = field(Id), HasGrand = const(true)));
        }
        // A system table as the CalcFormula table.
        field(10; UserCount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count(User);
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure CalcSumHere(): Integer
    begin
        CalcFields(SumAmount);
        exit(SumAmount);
    end;
}

tableextension 95501 "LT TFF Parent Ext" extends "LT TFF Parent"
{
    fields
    {
        field(95501; ExtCount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("LT TFF Child" where(ParentId = field(Id)));
        }
    }
}

table 95502 "LT TFF Child"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentId; Integer) { }
        field(3; Amount; Integer) { }
        field(4; HasGrand; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("LT TFF Grand" where(ChildId = field(Id)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 95503 "LT TFF Grand"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; ChildId; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 95504 "LT TFF Temp Card"
{
    PageType = Card;
    SourceTable = "LT TFF Parent";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(SumCtl; Rec.SumAmount) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 1;
        Rec.Insert();
    end;
}

page 95505 "LT TFF Buffer Card"
{
    PageType = Card;
    SourceTable = "LT TFF Parent";
    SourceTableTemporary = true;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(ShownCtl; Shown) { ApplicationArea = All; }
        }
    }

    var
        Shown: Integer;

    trigger OnOpenPage()
    begin
        Rec.Id := 1;
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.CalcFields(SumAmount);
        Shown := Rec.SumAmount;
    end;
}

permissionset 95500 "LT TFF Parent R"
{
    Assignable = true;
    Permissions = tabledata "LT TFF Parent" = R;
}

permissionset 95501 "LT TFF Other"
{
    Assignable = true;
    Permissions = tabledata "LT TFF Grand" = I;
}

permissionset 95502 "LT TFF Child R"
{
    Assignable = true;
    Permissions = tabledata "LT TFF Child" = R;
}

permissionset 95503 "LT TFF Excluded"
{
    Assignable = true;
    IncludedPermissionSets = "LT TFF Both R";
    ExcludedPermissionSets = "LT TFF Child R";
}

permissionset 95504 "LT TFF Both R"
{
    Assignable = true;
    IncludedPermissionSets = "LT TFF Parent R", "LT TFF Child R";
}

table 95506 "LT TFF Temp Type"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; SumAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LT TFF Child".Amount where(ParentId = field(Id)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

permissionset 95505 "LT TFF Grand R"
{
    Assignable = true;
    Permissions = tabledata "LT TFF Grand" = R;
}

report 95520 "LT TFF Report"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Temp: Record "LT TFF Parent" temporary;
    begin
        Temp.Id := 1;
        Temp.Insert();
        Temp.CalcFields(SumAmount);
    end;
}

table 95521 "LT TFF Company Count"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Companies; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count(Company);
        }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 95524 "Neighbor TFF Route"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; SumAmount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("LT TFF Child".Amount where(ParentId = field(Id)));
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure FieldRefHere(): Text
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        RecRef.GetTable(Rec);
        FldRef := RecRef.Field(FieldNo(SumAmount));
        FldRef.CalcField();
        exit(Format(FldRef.Value));
    end;

    procedure CountHere(): Text
    begin
        SetFilter(SumAmount, '>11');
        exit(Format(Count()));
    end;

    procedure FindFirstHere(): Text
    begin
        SetFilter(SumAmount, '>11');
        exit(Format(FindFirst()) + ' ' + Format(Id));
    end;
}

page 95525 "Neighbor TFF Route Card"
{
    PageType = Card;
    SourceTable = "Neighbor TFF Route";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(ShownCtl; Shown) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ByFieldRef)
            {
                trigger OnAction()
                var
                    RecRef: RecordRef;
                    FldRef: FieldRef;
                begin
                    RecRef.GetTable(Rec);
                    FldRef := RecRef.Field(Rec.FieldNo(SumAmount));
                    FldRef.CalcField();
                    Shown := Format(FldRef.Value);
                end;
            }
            action(ByCount)
            {
                trigger OnAction()
                begin
                    Rec.SetFilter(SumAmount, '>11');
                    Shown := Format(Rec.Count());
                    Rec.SetRange(SumAmount);
                end;
            }
            action(ByFindFirst)
            {
                trigger OnAction()
                begin
                    Rec.SetFilter(SumAmount, '>11');
                    Shown := Format(Rec.FindFirst()) + ' ' + Format(Rec.Id);
                    Rec.SetRange(SumAmount);
                end;
            }
        }
    }

    var
        Shown: Text;

    trigger OnOpenPage()
    begin
        Rec.Id := 1;
        Rec.Insert();
    end;
}

codeunit 95526 "Neighbor TFF Helper"
{
    procedure CalcBuffer()
    var
        Temp: Record "LT TFF Parent" temporary;
    begin
        Temp.Id := 1;
        Temp.Insert();
        Temp.CalcFields(SumAmount);
        if Temp.SumAmount <> 12 then
            Error('Sum was %1', Temp.SumAmount);
    end;
}

report 95527 "Neighbor TFF Caller"
{
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Helper: Codeunit "Neighbor TFF Helper";
    begin
        Helper.CalcBuffer();
    end;
}
