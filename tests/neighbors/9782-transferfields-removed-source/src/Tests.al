// Each test copies with TransferFields from a source whose field 5 (Option), 6 (Enum) or 7 (Integer) is declared
// ObsoleteState = Removed, and checks that the live target field kept its seeded value. One fact differs per test from the
// NP shape (Option, same members, InitPrimaryKeyFields false, one app).
codeunit 50420 "NTR Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure SameMembers_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.Opt := Tgt.Opt::Beta; Tgt.Kind := Tgt.Kind::Beta; Tgt.Num := 7;
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.Opt) + Format(Tgt.Kind), 'T5BetaBeta');
    end;

    [Test]
    procedure SameMembers_Default()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt";
    begin
        Src."No." := 'A'; Src.Keep := 5;
        Tgt."No." := 'T'; Tgt.Opt := Tgt.Opt::Beta; Tgt.Kind := Tgt.Kind::Beta;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.Opt) + Format(Tgt.Kind), 'A5BetaBeta');
    end;

    [Test]
    procedure IntegerSkipTrueInitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt";
    begin
        Tgt.Num := 7;
        Tgt.TransferFields(Src, false, true);
        Check(Format(Tgt.Num), '7');
    end;

    [Test]
    procedure FewerMembers_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Fewer";
    begin
        Tgt.Opt := Tgt.Opt::Alpha;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Alpha');
    end;

    [Test]
    procedure MoreMembers_SkipTrueInitPkTrue()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt More";
    begin
        Tgt.Opt := Tgt.Opt::Gamma;
        Tgt.TransferFields(Src, true, true);
        Check(Format(Tgt.Opt), 'Gamma');
    end;

    [Test]
    procedure MoreMembers_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt More";
    begin
        Tgt.Opt := Tgt.Opt::Gamma;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Gamma');
    end;

    [Test]
    procedure OtherNames_SkipTrueInitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Other Names";
    begin
        Tgt.Opt := Tgt.Opt::Blue;
        Tgt.TransferFields(Src, false, true);
        Check(Format(Tgt.Opt), 'Blue');
    end;

    [Test]
    procedure IntoCode20_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Code20";
    begin
        Tgt.Opt := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt.Opt, 'KEEP');
    end;

    [Test]
    procedure EnumIntoOtherEnum_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Other Enum";
    begin
        Tgt.Kind := Tgt.Kind::Beta;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Kind), 'Beta');
    end;

    [Test]
    procedure SourceOfOtherApp_InitPkFalse()
    var Src: Record "NTR Other Src"; Tgt: Record "NTR Tgt";
    begin
        Tgt.Opt := Tgt.Opt::Beta;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Beta');
    end;

    [Test]
    procedure RemovedTargetLiveSource_InitPkFalse()
    var Src: Record "NTR Src Live Tgt Removed"; Tgt: Record "NTR Tgt Removed";
    begin
        Src."No." := 'A'; Src.Opt := Src.Opt::Alpha; Src.Keep := 5;
        Tgt."No." := 'T';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep), 'T5');
    end;

    [Test]
    procedure OtherNames_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Other Names";
    begin
        Tgt.Opt := Tgt.Opt::Blue;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Blue');
    end;

    [Test]
    procedure OtherOrder_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Other Order";
    begin
        Tgt.Opt := Tgt.Opt::Beta;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Beta');
    end;

    [Test]
    procedure PartialOverlap_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Partial Overlap";
    begin
        Tgt.Opt := Tgt.Opt::Blue;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Blue');
    end;

    [Test]
    procedure OtherFirstMember_InitPkFalse()
    var Src: Record "NTR Src"; Tgt: Record "NTR Tgt Other First";
    begin
        Tgt.Opt := Tgt.Opt::Blue;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Opt), 'Blue');
    end;

    [Test]
    procedure ExtensibleEnum_InitPkFalse()
    var Src: Record "NTR Src Open Enum"; Tgt: Record "NTR Tgt Open Enum";
    begin
        Tgt.Kind := Tgt.Kind::Alpha;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Kind), 'Alpha');
    end;

    [Test]
    procedure NoExtensibleProperty_InitPkFalse()
    var Src: Record "NTR Src Default Enum"; Tgt: Record "NTR Tgt Default Enum";
    begin
        Tgt.Kind := Tgt.Kind::Alpha;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Kind), 'Alpha');
    end;

    [Test]
    procedure EnumOfOtherApp_InitPkFalse()
    var Src: Record "NTR Src Dep Enum"; Tgt: Record "NTR Tgt Dep Enum";
    begin
        Tgt.Kind := Tgt.Kind::Alpha;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Kind), 'Alpha');
    end;

    [Test]
    procedure ExtendedEnum_InitPkFalse()
    var Src: Record "NTR Src Extended Enum"; Tgt: Record "NTR Tgt Extended Enum";
    begin
        Tgt.Kind := Tgt.Kind::Alpha;
        Tgt.TransferFields(Src, false);
        Check(Format(Tgt.Kind), 'Alpha');
    end;
}
