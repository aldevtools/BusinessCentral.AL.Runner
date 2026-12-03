// Each test copies with TransferFields from a source whose Code or Text field is declared ObsoleteState = Removed and
// checks that the live target field of that number kept its seeded value. One fact differs per test from the shape
// Code[10] into Code[20], default arguments, one app.
codeunit 50480 "NRC Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Code20_Default()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.C20 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.C20, 'A5KEEP');
    end;

    [Test]
    procedure Code10_InitPkFalse()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt C10";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code5_SkipTrue()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt C5";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, true, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Text30_InitPkFalseSkipTrue()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt T30";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.F := 'Keep';
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5Keep');
    end;

    [Test]
    procedure ExtensionFields_OtherAppTables()
    var Cust: Record "NRC Cust"; Cont: Record "NRC Cont";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe';
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;

    [Test]
    procedure RemovedCode20Source()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt Long";
    begin
        Tgt.Long := 'LONG';
        Tgt.TransferFields(Src);
        Check(Tgt.Long, 'LONG');
    end;

    [Test]
    procedure Text50Target()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt T50";
    begin
        Tgt.F := 'Keep';
        Tgt.TransferFields(Src);
        Check(Tgt.F, 'Keep');
    end;

    [Test]
    procedure Text140_PendingTarget()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt P140";
    begin
        Tgt.F := 'Keep';
        Tgt.TransferFields(Src);
        Check(Tgt.F, 'Keep');
    end;

    [Test]
    procedure Text140_TemporarySource()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC Tgt P140";
    begin
        Src."No." := 'A';
        Src.Insert();
        Tgt.F := 'Keep';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Tgt.F, 'AKeep');
    end;

    // Not measured: an Integer or Date target, a removed field of another app.

    [Test]
    procedure DateTarget()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt Date";
    begin
        Tgt.F := 20260101D;
        Tgt.TransferFields(Src);
        Check(Format(Tgt.F, 0, 9), '2026-01-01');
    end;

    [Test]
    procedure IntegerTarget()
    var Src: Record "NRC Src"; Tgt: Record "NRC Tgt Int";
    begin
        Tgt.F := 7;
        Tgt.TransferFields(Src);
        Check(Format(Tgt.F), '7');
    end;

    [Test]
    procedure RemovedFieldOfOtherApp()
    var Src: Record "NRC Other Src"; Tgt: Record "NRC Tgt";
    begin
        Tgt.C20 := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt.C20, 'KEEP');
    end;
}
