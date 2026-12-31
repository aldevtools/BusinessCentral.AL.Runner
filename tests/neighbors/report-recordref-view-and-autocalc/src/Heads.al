table 50310 "PB Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Note; Blob) { }
        field(4; Note2; Blob) { }
        field(5; Entries; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("PB Child" where(Head = field("No.")));
        }
        field(6; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("PB Child".Qty where(Head = field("No.")));
        }
    }
    keys
    {
        key(PK; "No.") { }
        key(K2; Name) { }
    }
}

table 50311 "PB Child"
{
    fields
    {
        field(1; Head; Code[10]) { }
        field(2; LineNo; Integer) { }
        field(3; Qty; Integer) { }
    }
    keys { key(PK; Head, LineNo) { } }
}

codeunit 50312 "PB Log"
{
    SingleInstance = true;

    var
        Value: Text;

    procedure Set(NewValue: Text)
    begin
        Value := NewValue;
    end;

    procedure Get(): Text
    begin
        exit(Value);
    end;
}

codeunit 50313 "PB Export"
{
    procedure Obs(var Head: Record "PB Head"): Text
    begin
        exit(StrSubstNo('[%1 h=%2/%3 e=%4 s=%5]', Head."No.", Format(Head.Note.HasValue(), 0, 2), Format(Head.Note2.HasValue(), 0, 2), Head.Entries, Head.Total));
    end;

    procedure Walk(var Head: Record "PB Head") R: Text
    begin
        R := Obs(Head);
        R += 'F=' + Head.GetFilters() + ' V=' + Head.GetView(false);
        if Head.FindFirst() then;
        R += ' first' + Obs(Head);
        if Head.Next() <> 0 then;
        R += ' next' + Obs(Head);
    end;

    procedure OneHop(Head: Record "PB Head"): Text
    begin
        exit(Walk(Head));
    end;

    procedure VarSetTable(Source: Variant): Text
    var
        Head: Record "PB Head";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Source);
        RecRef.SetTable(Head);
        exit(Walk(Head));
    end;

    procedure IntoUsedTarget(var Head: Record "PB Head"): Text
    var
        Target: Record "PB Head";
        RecRef: RecordRef;
    begin
        Target.SetAutoCalcFields(Note2);
        Target.SetRange("No.", 'A', 'B');
        RecRef.GetTable(Head);
        RecRef.SetTable(Target);
        exit(Walk(Target));
    end;
}

report 50314 "PB Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Header; "PB Head")
        {
            DataItemTableView = sorting("No.");

            trigger OnPreDataItem()
            begin
                SetAutoCalcFields(Note, Note2, Entries, Total);
                SetFilter(Name, '<>first');
            end;

            trigger OnAfterGetRecord()
            var
                Export: Codeunit "PB Export";
            begin
                if "No." = 'B' then
                    Out := Export.OneHop(Header);
            end;
        }
    }

    trigger OnPostReport()
    var
        Log: Codeunit "PB Log";
    begin
        Log.Set(Out);
    end;

    var
        Out: Text;
}

report 50328 "PD Own Proc"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Integer; "PA Line")
        {
            DataItemTableView = where(Code = const('NONE'));
        }
    }

    trigger OnPostReport()
    var
        Head: Record "PB Head";
        Log: Codeunit "PB Log";
    begin
        if FilterGroupThree then
            Head.FilterGroup(3);
        if FilterGroupThree then
            Head.SetFilter(Name, '<>first');
        Head.FilterGroup(0);
        Head.SetAutoCalcFields(Note, Note2, Entries, Total);
        Head.FindFirst();
        Log.Set(Own(Head));
    end;

    local procedure Own(H: Record "PB Head"): Text
    var
        Export: Codeunit "PB Export";
    begin
        exit(Export.Walk(H));
    end;

    procedure Setup(NewFilterGroupThree: Boolean)
    begin
        FilterGroupThree := NewFilterGroupThree;
    end;

    var
        FilterGroupThree: Boolean;
}
