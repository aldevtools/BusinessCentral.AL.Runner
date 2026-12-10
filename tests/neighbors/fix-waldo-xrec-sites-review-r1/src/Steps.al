// Neighbor shapes of review round 1 of runner PR 10203 (H4), adapted from the probe of that round (BC 29.0 standalone): on a
// codeunit Validate's own level, whole writes by a table procedure and record work in the nested field trigger. The outer
// trigger and the table procedure log the implicit xRec only; BC showed it unchanged in every cell.

table 51830 "NXC Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[20]) { }
        field(2; Ref; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXC Log";
                Mgt: Codeunit "NXC Mgt";
            begin
                Log.Add('T' + ' x=' + xRec."Key" + '/' + xRec."No." + '/' + Format(xRec.Cost) + '/' + xRec.Name);
                Mgt.ValidateRef(Rec);
                Log.Add('T2' + ' x=' + xRec."Key" + '/' + xRec."No." + '/' + Format(xRec.Cost) + '/' + xRec.Name);
            end;
        }
        field(3; "No."; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXC Log";
            begin
                case Log.Inner() of
                    'modify':
                        Rec.Modify(true);
                    'rename':
                        Rec.Rename('L9');
                end;
            end;
        }
        field(4; Cost; Decimal) { }
        field(5; Name; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }

    procedure UpdateCost()
    var
        Log: Codeunit "NXC Log";
        Other: Record "NXC Line";
        OtherTable: Record "NXC Other";
        RecRef: RecordRef;
    begin
        case Log.Mode() of
            'assign-other-key':
                begin
                    Other.Get('L2');
                    Rec := Other;
                end;
            'tf-other-table':
                begin
                    OtherTable.Get('O1');
                    Rec.TransferFields(OtherTable);
                end;
            'settable-other-key':
                begin
                    Other.Get('L2');
                    RecRef.GetTable(Other);
                    RecRef.SetTable(Rec);
                end;
        end;
        Log.Add('P' + ' x=' + xRec."Key" + '/' + xRec."No." + '/' + Format(xRec.Cost) + '/' + xRec.Name);
    end;
}

table 51831 "NXC Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[20]) { }
        field(3; "No."; Code[20]) { }
        field(4; Cost; Decimal) { }
        field(5; Name; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 51832 "NXC Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;
        CurInner: Text;

    procedure Reset(NewMode: Text; NewInner: Text)
    begin
        Lines := '';
        CurMode := NewMode;
        CurInner := NewInner;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Inner(): Text
    begin
        exit(CurInner);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Text(): Text
    begin
        exit(Lines);
    end;
}

codeunit 51833 "NXC Mgt"
{
    procedure ValidateRef(var Line: Record "NXC Line")
    begin
        Line.Validate("No.", 'NO1');
        Line.UpdateCost();
    end;
}

codeunit 51834 "NXC Help"
{
    procedure Run(Mode: Text; Inner: Text)
    var
        Line: Record "NXC Line";
        OtherTable: Record "NXC Other";
        Log: Codeunit "NXC Log";
        Want: Text;
    begin
        Line.DeleteAll();
        OtherTable.DeleteAll();
        Seed('L1', 'OLDNO', 1, 'N1');
        Seed('L2', 'NO2', 2, 'N2');
        OtherTable."Key" := 'O1';
        OtherTable."No." := 'ONO';
        OtherTable.Cost := 3;
        OtherTable.Name := 'ON';
        OtherTable.Insert(false);
        Log.Reset(Mode, Inner);
        Line.Get('L1');
        Line.Name := 'MID';
        Line.Validate(Ref, 'R');
        Want := 'T x=L1/OLDNO/1/MID;P x=L1/OLDNO/1/MID;T2 x=L1/OLDNO/1/MID;';
        if Log.Text() <> Want then
            Error('log %1, want %2', Log.Text(), Want);
    end;

    local procedure Seed(KeyValue: Code[20]; NoValue: Code[20]; CostValue: Decimal; NameValue: Text[30])
    var
        Line: Record "NXC Line";
    begin
        Line."Key" := KeyValue;
        Line."No." := NoValue;
        Line.Cost := CostValue;
        Line.Name := NameValue;
        Line.Insert(false);
    end;
}

codeunit 51840 "NXC AssignOtherKey"
{
    Subtype = Test;

    [Test]
    procedure AssignOtherKey()
    var
        H: Codeunit "NXC Help";
    begin
        H.Run('assign-other-key', '');
    end;
}

codeunit 51841 "NXC TransferFieldsOtherTable"
{
    Subtype = Test;

    [Test]
    procedure TransferFieldsOtherTable()
    var
        H: Codeunit "NXC Help";
    begin
        H.Run('tf-other-table', '');
    end;
}

codeunit 51842 "NXC SetTableOtherKey"
{
    Subtype = Test;

    [Test]
    procedure SetTableOtherKey()
    var
        H: Codeunit "NXC Help";
    begin
        H.Run('settable-other-key', '');
    end;
}

codeunit 51843 "NXC InnerModifyTrue"
{
    Subtype = Test;

    [Test]
    procedure InnerModifyTrue()
    var
        H: Codeunit "NXC Help";
    begin
        H.Run('', 'modify');
    end;
}

codeunit 51844 "NXC InnerRename"
{
    Subtype = Test;

    [Test]
    procedure InnerRename()
    var
        H: Codeunit "NXC Help";
    begin
        H.Run('', 'rename');
    end;
}
