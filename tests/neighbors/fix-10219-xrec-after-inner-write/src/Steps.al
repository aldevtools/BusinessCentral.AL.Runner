// Neighbor shapes of runner issue 10219 (assumption xrec-after-nested-write, corpus PR 1885 XRecValidateSteps.al Inner_*):
// the outer field trigger calls a codeunit procedure with Rec by var, which validates "No." and then calls the table
// procedure UpdateCost; the "No." trigger writes the row first. One fact of the measured shape changes per test.

table 51900 "NXW Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[20]) { }
        field(2; Ref; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXW Log";
                Mgt: Codeunit "NXW Mgt";
            begin
                Log.Add('T x=' + Fmt(xRec));
                Mgt.ValidateRef(Rec);
                Log.Add('T2 x=' + Fmt(xRec));
            end;
        }
        field(3; "No."; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXW Log";
                Mgt: Codeunit "NXW Mgt";
                Other: Record "NXW Line";
            begin
                case Log.Mode() of
                    'rename-n2':
                        begin
                            Rec.Rename('L9');
                            Log.Add('N2 x=' + Fmt(xRec));
                        end;
                    'rename-cu-n2':
                        begin
                            Mgt.RenameLine(Rec);
                            Log.Add('N2 x=' + Fmt(xRec));
                        end;
                    'modify', 'modify-own-insert':
                        Rec.Modify(true);
                    'rename':
                        Rec.Rename('L9');
                    'delete':
                        Rec.Delete(true);
                    'modify-false':
                        Rec.Modify(false);
                    'delete-false':
                        Rec.Delete(false);
                    'other-modify':
                        begin
                            Other.Get(Rec."Key");
                            Other.Cost := 9;
                            Other.Modify(true);
                        end;
                    'proc-modify':
                        DoModify();
                    'modify-twice':
                        begin
                            Rec.Modify(true);
                            Rec.Modify(true);
                        end;
                end;
            end;
        }
        field(4; Cost; Decimal) { }
        field(5; Name; Text[30]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }

    procedure Fmt(R: Record "NXW Line"): Text
    begin
        exit(R."Key" + '/' + R."No." + '/' + Format(R.Cost) + '/' + R.Name);
    end;

    local procedure DoModify()
    begin
        Rec.Modify(true);
    end;

    procedure UpdateCost()
    var
        Log: Codeunit "NXW Log";
    begin
        Log.Add('P x=' + Fmt(xRec));
    end;
}

table 51901 "NXW Line2"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[20]) { }
        field(2; Ref; Code[20])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NXW Log";
                Mgt: Codeunit "NXW Mgt";
            begin
                Log.Add('T x=' + Fmt(xRec));
                Mgt.ValidateRef2(Rec);
                Log.Add('T2 x=' + Fmt(xRec));
            end;
        }
        field(3; "No."; Code[20])
        {
            trigger OnValidate()
            begin
                Rec.Modify(true);
            end;
        }
        field(4; Cost; Decimal) { }
        field(5; Name; Text[30]) { }
        field(6; Key2; Code[20]) { }
    }
    keys { key(PK; "Key", Key2) { Clustered = true; } }

    procedure Fmt(R: Record "NXW Line2"): Text
    begin
        exit(R."Key" + '/' + R."No." + '/' + Format(R.Cost) + '/' + R.Name);
    end;

    procedure UpdateCost()
    var
        Log: Codeunit "NXW Log";
    begin
        Log.Add('P x=' + Fmt(xRec));
    end;
}

codeunit 51902 "NXW Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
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

codeunit 51903 "NXW Mgt"
{
    procedure ValidateRef(var Line: Record "NXW Line")
    var
        Log: Codeunit "NXW Log";
    begin
        if Log.Mode() = 'cu-modify' then
            Line.Modify(true);
        Line.Validate("No.", 'NO1');
        Line.UpdateCost();
    end;

    procedure RenameLine(var Line: Record "NXW Line")
    begin
        Line.Rename('L9');
    end;

    procedure ValidateRef2(var Line: Record "NXW Line2")
    begin
        Line.Validate("No.", 'NO1');
        Line.UpdateCost();
    end;
}

codeunit 51904 "NXW Help"
{
    procedure Run(Mode: Text)
    var
        Line: Record "NXW Line";
        Line2: Record "NXW Line2";
        Log: Codeunit "NXW Log";
        Want: Text;
    begin
        Line.DeleteAll();
        Line2.DeleteAll();
        Want := 'T x=L1/OLDNO/1/MID;P x=L1/OLDNO/1/MID;T2 x=L1/OLDNO/1/MID;';
        case Mode of
            // Inner_Rename :442 (corpus PR 1885): after its own Rename the nested trigger reads the record before it.
            'rename-n2':
                Want := 'T x=L1/OLDNO/1/MID;N2 x=L1/NO1/1/MID;P x=L1/OLDNO/1/MID;T2 x=L1/OLDNO/1/MID;';
            // A Rename by a codeunit that got Rec by var: not measured, main's xRec.
            'rename-cu-n2':
                Want := 'T x=L1/OLDNO/1/MID;N2 x=L1/OLDNO/1/MID;P x=L1/OLDNO/1/MID;T2 x=L1/OLDNO/1/MID;';
        end;
        Log.Reset(Mode);
        if Mode = 'twokey-modify' then begin
            Line2."Key" := 'L1';
            Line2."No." := 'OLDNO';
            Line2.Cost := 1;
            Line2.Name := 'N1';
            Line2.Insert(false);
            Line2.Get('L1', '');
            Line2.Name := 'MID';
            Line2.Validate(Ref, 'R');
        end else begin
            Line."Key" := 'L1';
            Line."No." := 'OLDNO';
            Line.Cost := 1;
            Line.Name := 'N1';
            Line.Insert(false);
            if Mode <> 'modify-own-insert' then
                Line.Get('L1');
            Line.Name := 'MID';
            Line.Validate(Ref, 'R');
        end;
        if Log.Text() <> Want then
            Error('log %1, want %2', Log.Text(), Want);
    end;

    // The nested trigger's Rename under a Validate called straight from the test, no outer Validate: not measured, main's xRec.
    procedure RunDirect()
    var
        Line: Record "NXW Line";
        Log: Codeunit "NXW Log";
    begin
        Line.DeleteAll();
        Log.Reset('rename-n2');
        Line."Key" := 'L1';
        Line."No." := 'OLDNO';
        Line.Cost := 1;
        Line.Name := 'N1';
        Line.Insert(false);
        Line.Get('L1');
        Line.Name := 'MID';
        Line.Validate("No.", 'NO1');
        if Log.Text() <> 'N2 x=L1/OLDNO/1/MID;' then
            Error('log %1', Log.Text());
    end;
}

codeunit 51910 "NXW ModifyTrue"
{
    Subtype = Test;

    [Test]
    procedure ModifyTrue()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('modify');
    end;
}

codeunit 51911 "NXW Rename"
{
    Subtype = Test;

    [Test]
    procedure Rename()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('rename');
    end;
}

codeunit 51912 "NXW DeleteTrue"
{
    Subtype = Test;

    [Test]
    procedure DeleteTrue()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('delete');
    end;
}

codeunit 51913 "NXW ModifyFalse"
{
    Subtype = Test;

    [Test]
    procedure ModifyFalse()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('modify-false');
    end;
}

codeunit 51914 "NXW DeleteFalse"
{
    Subtype = Test;

    [Test]
    procedure DeleteFalse()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('delete-false');
    end;
}

codeunit 51915 "NXW OtherVariableModify"
{
    Subtype = Test;

    [Test]
    procedure OtherVariableModify()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('other-modify');
    end;
}

codeunit 51916 "NXW ModifyInTableProcedure"
{
    Subtype = Test;

    [Test]
    procedure ModifyInTableProcedure()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('proc-modify');
    end;
}

codeunit 51917 "NXW TwoModifies"
{
    Subtype = Test;

    [Test]
    procedure TwoModifies()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('modify-twice');
    end;
}

codeunit 51918 "NXW CodeunitModifiesFirst"
{
    Subtype = Test;

    [Test]
    procedure CodeunitModifiesFirst()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('cu-modify');
    end;
}

codeunit 51919 "NXW BufferFromOwnInsert"
{
    Subtype = Test;

    [Test]
    procedure BufferFromOwnInsert()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('modify-own-insert');
    end;
}

codeunit 51920 "NXW TwoKeyFieldsModify"
{
    Subtype = Test;

    [Test]
    procedure TwoKeyFieldsModify()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('twokey-modify');
    end;
}

codeunit 51921 "NXW RenameN2"
{
    Subtype = Test;

    [Test]
    procedure RenameN2()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('rename-n2');
    end;
}

codeunit 51922 "NXW RenameByCodeunitN2"
{
    Subtype = Test;

    [Test]
    procedure RenameByCodeunitN2()
    var
        H: Codeunit "NXW Help";
    begin
        H.Run('rename-cu-n2');
    end;
}

codeunit 51923 "NXW RenameDirectN2"
{
    Subtype = Test;

    [Test]
    procedure RenameDirectN2()
    var
        H: Codeunit "NXW Help";
    begin
        H.RunDirect();
    end;
}
