// Each test copies with TransferFields from a source with a removed Code or Text field and checks that the live target field of
// that number kept its seeded value, the live fields being copied. The measured cells of corpus PR 2067, one app, built in
// memory: Code[10] into Code[5] in the four argument forms and from a temporary source, other lengths and types, a Pending
// target, and Code[20] extension fields of one app on two tables of another app. Served on the head, refused on main.
codeunit 50480 "NRC Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Code10_IntoCode5_Default()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_InitPkFalse()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SkipTrue()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, true, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_InitPkFalseSkipTrue()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false, true);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code20_IntoCode250_Default()
    var Src: Record "NRC Src"; Tgt: Record "NRC T12 C250";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Text30_IntoText5_Default()
    var Src: Record "NRC Src"; Tgt: Record "NRC T13 Text5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Text140_IntoText2048_Default()
    var Src: Record "NRC Src"; Tgt: Record "NRC T14 Text2048";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoPendingText2048_Default()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Text2048 Pending";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_Default()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Src.Insert();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode20_OtherAppTables_InitPkFalse()
    var Cust: Record "NRC Cust"; Cont: Record "NRC Cont";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe';
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust, false);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'K1ProbeKEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByGet()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src); Src.Get('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode20_SourceReadByGet()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C20";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Del.DeleteAll(); Src.Insert(); Clear(Src); Src.Get('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode10_SourceReadByGet()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C10";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Del.DeleteAll(); Src.Insert(); Clear(Src); Src.Get('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoText30_SourceReadByGet()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 Text30";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Del.DeleteAll(); Src.Insert(); Clear(Src); Src.Get('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherAppTables_Default()
    var Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe';
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherAppTables_FindFirst_InitPkFalse()
    var Del: Record "NRC Cust2"; Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe'; Del.DeleteAll(); Cust.Insert(); Clear(Cust);
        Cust.SetRange("No.", 'C1'); Cust.FindFirst();
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust, false);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'K1ProbeKEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_NeverInserted()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_InsertThenModify()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Src.Insert();
        Src.Keep := 6; Src.Modify();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A6KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_GetAfterInsert()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Src.Insert();
        Clear(Src); Src.Get('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    local procedure MakeSrc()
    var Maker: Record "NRC Src";
    begin
        Maker.DeleteAll();
        Maker."No." := 'A'; Maker.Keep := 5; Maker.Insert();
    end;

    local procedure MakeCust()
    var Maker: Record "NRC Cust2";
    begin
        Maker.DeleteAll();
        Maker."No." := 'C1'; Maker.Name := 'Probe'; Maker.Insert();
    end;

    [Test]
    procedure Code10_IntoCode20_OtherVarGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C20";
    begin
        MakeSrc();
        Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode10_OtherVarGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C10";
    begin
        MakeSrc();
        Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoText30_OtherVarGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Text30";
    begin
        MakeSrc();
        Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherVarGet()
    var Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        MakeCust();
        Cust.Get('C1');
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;

    [Test]
    procedure Code10_IntoCode20_OtherVarFindFirst()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C20";
    begin
        MakeSrc();
        Src.SetRange("No.", 'A'); Src.FindFirst();
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode10_OtherVarFindFirst()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C10";
    begin
        MakeSrc();
        Src.SetRange("No.", 'A'); Src.FindFirst();
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarFindFirst()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Src.SetRange("No.", 'A'); Src.FindFirst();
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoText30_OtherVarFindFirst()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Text30";
    begin
        MakeSrc();
        Src.SetRange("No.", 'A'); Src.FindFirst();
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherVarFindFirst()
    var Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        MakeCust();
        Cust.SetRange("No.", 'C1'); Cust.FindFirst();
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Commit(); Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherVarCommitGet()
    var Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        MakeCust();
        Commit(); Cust.Get('C1');
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;
}

codeunit 50481 "NRC Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure MakeSrcWithParent()
    var Maker: Record "NRC Src"; P: Record "NRC Parent";
    begin
        Maker.DeleteAll(); P.DeleteAll();
        P."No." := 'P1'; P.Insert();
        Maker."No." := 'A'; Maker.Keep := 5; Maker.Parent := 'P1'; Maker.Insert();
    end;

    local procedure RenameParent()
    var P: Record "NRC Parent";
    begin
        P.Get('P1'); P.Rename('P2');
    end;

    // A Rename of the parent rewrites the source row (its Parent field) after its Insert; the write log holds no entry for it.
    [Test]
    procedure Code10_IntoCode5_OtherVarGet_ParentRenamedAfterInsert()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrcWithParent(); RenameParent();
        Src.Get('A'); Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarFindFirst_ParentRenamedAfterInsert()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrcWithParent(); RenameParent();
        Src.SetRange("No.", 'A'); Src.FindFirst(); Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_StoredByGet_ParentRenamedAfterInsert()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5"; P: Record "NRC Parent"; Del: Record "NRC Src";
    begin
        Del.DeleteAll(); P.DeleteAll();
        P."No." := 'P1'; P.Insert();
        Src."No." := 'A'; Src.Keep := 5; Src.Parent := 'P1'; Src.Insert();
        RenameParent();
        Clear(Src); Src.Get('A'); Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_ParentRenamedBeforeCommit()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrcWithParent(); RenameParent(); Commit();
        Src.Get('A'); Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_ParentRenamedAfterCommit()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrcWithParent(); Commit(); RenameParent();
        Src.Get('A'); Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoLiveText2048_NotPending()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Text2048";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Text140_IntoPendingText2048()
    var Src: Record "NRC Src"; Tgt: Record "NRC T14 Text2048 Pending";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_InitPkFalse()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Src.Insert();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_NeverInserted_InitPkFalse()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_StoredSource_FilledByTransferFields_InitPkFalse()
    var Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Other."No." := 'A'; Other.Keep := 5; Tgt."No." := 'T';
        Other.DeleteAll(); Other.Insert(); Clear(Other); Other.Get('A');
        Src.TransferFields(Other);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySource_InsertThenTwoModifies()
    var Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Src.Insert();
        Src.Keep := 6; Src.Modify(); Src.Keep := 7; Src.Modify();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A7KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceFilledFromTemporary()
    var Tmp: Record "NRC Src" temporary; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Tmp."No." := 'A'; Tmp.Keep := 5; Tgt."No." := 'T'; Tmp.Insert();
        Src.TransferFields(Tmp);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceFilledFromInsertOnly()
    var Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5"; Del: Record "NRC Src";
    begin
        Other."No." := 'A'; Other.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Other.Insert();
        Src.TransferFields(Other);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByFindFirst()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.SetRange("No.", 'A'); Src.FindFirst();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByFindLast()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.SetRange("No.", 'A'); Src.FindLast();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByFindSet()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.SetRange("No.", 'A'); Src.FindSet();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByFindMinus()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.SetRange("No.", 'A'); Src.Find('-');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByFindSetNext()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.FindSet(); Src.Next();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceReadByGetBySystemId()
    var Id: Guid; Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert();
        Id := Src.SystemId; Clear(Src); Src.GetBySystemId(Id);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceGetThenDelete()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.Get('A'); Src.Delete();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceGetThenClear()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.Get('A'); Clear(Src); Src."No." := 'A'; Src.Keep := 5;
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceGetThenRename()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.Get('A'); Src.Rename('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceInsertCommitModify()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Commit();
        Src.Keep := 5; Src.Modify();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_InMemorySourceAfterGetBySystemId()
    var Id: Guid; Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Src.Insert(); Commit();
        Id := Src.SystemId; Clear(Src); Src.GetBySystemId(Id); Clear(Src); Src."No." := 'A'; Src.Keep := 5;
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceFilled_FindFirst()
    var Del: Record "NRC Src"; Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Other."No." := 'A'; Other.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Other.Insert(); Clear(Other);
        Other.SetRange("No.", 'A'); Other.FindFirst();
        Src.TransferFields(Other);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceFilled_CommitAfterFill()
    var Del: Record "NRC Src"; Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Other."No." := 'A'; Other.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Other.Insert(); Clear(Other);
        Other.Get('A'); Src.TransferFields(Other); Commit();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceFilled_NonDefaultFill()
    var Del: Record "NRC Src"; Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Other."No." := 'A'; Other.Keep := 5; Tgt."No." := 'T'; Del.DeleteAll(); Other.Insert(); Clear(Other);
        Other.Get('A'); Src.TransferFields(Other, true, true);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TargetInsertCommitModify()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Tgt.Insert(); Commit();
        Tgt.Keep := 3; Tgt.Modify(); Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TargetGetThenRename()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5"; Del: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Del.DeleteAll(); Tgt."No." := 'T'; Tgt.Insert(); Clear(Tgt); Tgt.Get('T'); Tgt.Rename('T');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherAppTables_FindLast()
    var Del: Record "NRC Cust2"; Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe'; Del.DeleteAll(); Cust.Insert(); Clear(Cust);
        Cust.FindLast();
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;

    local procedure MakeSrc()
    var Maker: Record "NRC Src";
    begin
        Maker.DeleteAll();
        Maker."No." := 'A'; Maker.Keep := 5; Maker.Insert();
    end;

    local procedure MakeCust()
    var Maker: Record "NRC Cust2";
    begin
        Maker.DeleteAll();
        Maker."No." := 'C1'; Maker.Name := 'Probe'; Maker.Insert();
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitFindFirst()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Commit(); Src.SetRange("No.", 'A'); Src.FindFirst();
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode20_OtherVarCommitGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C20";
    begin
        MakeSrc();
        Commit(); Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_InitPkFalse()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Src.Get('A');
        Tgt."No." := 'T'; Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T0KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_StoredSource_FilledByTransferFields()
    var Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Other."No." := 'A'; Other.Keep := 5; Tgt."No." := 'T';
        Other.DeleteAll(); Other.Insert(); Clear(Other); Other.Get('A');
        Src.TransferFields(Other);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    local procedure ModSrc(Renamed: Boolean)
    var Maker: Record "NRC Src";
    begin
        Maker.Get('A');
        if Renamed then
            Maker.Rename('A')
        else begin
            Maker.Keep := 6;
            Maker.Modify();
        end;
    end;

    [Test]
    procedure Code10_IntoCode5_SourceSetTableAfterRecRefFind()
    var Rr: RecordRef; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Tgt."No." := 'T';
        Rr.Open(50460); Rr.Field(1).SetRange('A'); Rr.FindFirst(); Rr.SetTable(Src);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceAssignedAfterGetBySystemId()
    var Id: Guid; Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Other.Get('A'); Id := Other.SystemId; Commit(); Clear(Other); Other.GetBySystemId(Id); Src := Other; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_SourceAssignedAfterGetRename()
    var Other: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Other.Get('A'); Other.Rename('A'); Src := Other; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySourceAssignedAfterGetBySystemId()
    var Id: Guid; Other: Record "NRC Src"; Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Other.Get('A'); Id := Other.SystemId; Commit(); Clear(Other); Other.GetBySystemId(Id); Src := Other; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporarySourceSetTable()
    var Rr: RecordRef; Src: Record "NRC Src" temporary; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Tgt."No." := 'T';
        Rr.Open(50460); Rr.Field(1).SetRange('A'); Rr.FindFirst(); Rr.SetTable(Src);
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_CommitAfterRead()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Src.Get('A'); Commit(); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarFindFirst_CommitAfterRead()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Src.SetRange("No.", 'A'); Src.FindFirst(); Commit(); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_StoredByGet_CommitAfterRead()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Del.DeleteAll(); Src.Insert(); Clear(Src);
        Src.Get('A'); Commit(); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_RollbackAfterRead()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc();
        Src.Get('A'); asserterror Error('x'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherVarGet_CommitAfterRead()
    var Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        MakeCust();
        Cust.Get('C1'); Commit();
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'C1ProbeKEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_RowModifiedByOtherVariable()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); ModSrc(false);
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarFindFirst_RowModifiedByOtherVariable()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); ModSrc(false);
        Src.SetRange("No.", 'A'); Src.FindFirst(); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_RowRenamedByOtherVariable()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); ModSrc(true);
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitGet_RowModifiedBeforeCommit()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); ModSrc(false); Commit();
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_RowModifiedAfterInsert()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); ModSrc(false);
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    local procedure DelSrc()
    var Maker: Record "NRC Src";
    begin
        Maker.Get('A');
        Maker.Delete();
    end;

    local procedure AddSrc()
    var Maker: Record "NRC Src";
    begin
        Maker."No." := 'B'; Maker.Keep := 5; Maker.Insert();
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitGet_ModifiedAfterTheGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); Src.Get('A'); ModSrc(false); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitGet_RenamedAfterTheGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); Src.Get('A'); ModSrc(true); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitGet_DeletedAfterTheGet()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); Src.Get('A'); DelSrc(); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarCommitGet_SecondRowInsertedAfterCommit()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit(); AddSrc(); Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_RowInsertedByGuardedRun()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        MakeSrc(); Commit();
        if Codeunit.Run(Codeunit::"NRC Maker") then;
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_RowInsertedByGuardedRunAlone()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        if Codeunit.Run(Codeunit::"NRC Maker") then;
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TargetFilledByAssignment()
    var Tgt2: Record "NRC T11 C5"; Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt2."No." := 'T'; Tgt := Tgt2;
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_FromEarlierTest_1Insert()
    begin
        MakeSrc();
    end;

    [Test]
    procedure Code10_IntoCode5_OtherVarGet_FromEarlierTest_2Get()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src.Get('A'); Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TemporaryTarget()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5" temporary;
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode5_TargetInserted()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T'; Tgt.Insert();
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src, false);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'T5KEEP');
    end;

    [Test]
    procedure Code10_IntoCode20()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 C20";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoText30()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Text30";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoInteger()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Int";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 7;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F), 'A57');
    end;

    [Test]
    procedure Text50_IntoCode5()
    var Src: Record "NRC Src"; Tgt: Record "NRC T15 C5";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Text140_IntoText50()
    var Src: Record "NRC Src"; Tgt: Record "NRC T14 Text50";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;

    [Test]
    procedure Code10_IntoDate()
    var Src: Record "NRC Src"; Tgt: Record "NRC T11 Date";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Tgt.F := 20260101D;
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Format(Tgt.F, 0, 9), 'A52026-01-01');
    end;

    [Test]
    procedure ExtensionCode10_IntoCode20_OtherAppTables_InitPkFalse()
    var Cust: Record "NRC Cust2"; Cont: Record "NRC Cont2";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Probe';
        Cont."No." := 'K1'; Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust, false);
        Check(Cont."No." + Cont.Name + Cont."Prior No.", 'K1ProbeKEEP');
    end;

    [Test]
    procedure OtherAppSource_Code10_IntoCode5()
    var Src: Record "NRC Other Src"; Tgt: Record "NRC T11 C5";
    begin
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt.F, 'KEEP');
    end;

    [Test]
    procedure Code20_IntoCode250_SourceReadByGet()
    var Del: Record "NRC Src"; Src: Record "NRC Src"; Tgt: Record "NRC T12 C250";
    begin
        Src."No." := 'A'; Src.Keep := 5; Tgt."No." := 'T';
        Del.DeleteAll(); Src.Insert(); Clear(Src); Src.Get('A');
        Tgt.F := 'KEEP';
        Tgt.TransferFields(Src);
        Check(Tgt."No." + Format(Tgt.Keep) + Tgt.F, 'A5KEEP');
    end;
}

codeunit 50482 "NRC Maker"
{
    trigger OnRun()
    var Maker: Record "NRC Src";
    begin
        Maker.DeleteAll();
        Maker."No." := 'A'; Maker.Keep := 5; Maker.Insert();
    end;
}
