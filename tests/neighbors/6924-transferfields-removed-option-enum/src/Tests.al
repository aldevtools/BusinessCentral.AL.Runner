// TransferFields from a source whose field 3 is declared ObsoleteState = Removed into a live field 3, Option and Enum, tables of one app.
codeunit 50710 "NOE Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure OptionIntoEnum_Default()
    var Src: Record "NOE OE Src"; Tgt: Record "NOE OE Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'S3Sales Document');
    end;

    [Test]
    procedure OptionIntoEnum_SkipTrue()
    var Src: Record "NOE OE Src"; Tgt: Record "NOE OE Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'T3Sales Document');
    end;

    [Test]
    procedure EnumIntoOption_Default()
    var Src: Record "NOE EO Src"; Tgt: Record "NOE EO Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'S3Sales Document');
    end;

    [Test]
    procedure EnumIntoOption_SkipTrue()
    var Src: Record "NOE EO Src"; Tgt: Record "NOE EO Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'T3Sales Document');
    end;

    [Test]
    procedure OptionIntoOption_Default()
    var Src: Record "NOE OO Src"; Tgt: Record "NOE OO Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'S3Sales Document');
    end;

    [Test]
    procedure OptionIntoOption_SkipTrue()
    var Src: Record "NOE OO Src"; Tgt: Record "NOE OO Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'T3Sales Document');
    end;

    [Test]
    procedure EnumIntoEnum_Default()
    var Src: Record "NOE EE Src"; Tgt: Record "NOE EE Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'S3Sales Document');
    end;

    [Test]
    procedure EnumIntoEnum_SkipTrue()
    var Src: Record "NOE EE Src"; Tgt: Record "NOE EE Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'T3Sales Document');
    end;

    [Test]
    procedure OptionIntoEnum_MemberNamesDiffer_Default()
    var Src: Record "NOE OEDiffNames Src"; Tgt: Record "NOE OEDiffNames Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Other Document";
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'S3Other Document');
    end;

    [Test]
    procedure OptionIntoEnum_MemberNamesDiffer_SkipTrue()
    var Src: Record "NOE OEDiffNames Src"; Tgt: Record "NOE OEDiffNames Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Other Document";
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'T3Other Document');
    end;

    [Test]
    procedure OptionIntoEnum_EnumExtended_Default()
    var Src: Record "NOE OEExt Src"; Tgt: Record "NOE OEExt Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'S3Sales Document');
    end;

    [Test]
    procedure OptionIntoEnum_EnumExtended_SkipTrue()
    var Src: Record "NOE OEExt Src"; Tgt: Record "NOE OEExt Tgt";
    begin
        Src."No." := 'S'; Src.Keep := 3;
        Tgt."No." := 'T'; Tgt.Keep := 1; Tgt.X3 := Tgt.X3::"Sales Document";
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.X3), 'T3Sales Document');
    end;
}
