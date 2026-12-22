// Each test reads its cell under one GlobalLanguage and restores 1033. Da_ and En_: the cells of corpus PR 1862
// (TranslatedCaptionsDa.al) and, Da_Label_ with a corpus PR note, of corpus PRs 1880 (LabelMaxLengthShapesDa.al) and 1896
// (LabelMaxLengthGeneralDa.al), each measured on every supported major. Nb_: a neighbor shape no PR measures; it keeps
// main's answer.
codeunit 50505 "NB TC Tests"
{
    Subtype = Test;

    var
        TestNoWidthLbl: Label 'Tw', MaxLength = 6;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    // The UTF-16 code units of the value and its StrLen, as LabelMaxLengthShapesDa.al reads them.
    local procedure Units(Value: Text): Text
    var
        I: Integer;
        Code: Integer;
        Result: Text;
    begin
        for I := 1 to StrLen(Value) do begin
            Code := Value[I];
            Result += Format(Code) + ',';
        end;
        exit(Result + '|' + Format(StrLen(Value)));
    end;

    [Test]
    procedure Da_FieldCaption_NoCaption()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(NoCap), 'UdenTekst');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_FieldRefCaption_NoCaption()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        Check(RR.Field(2).Caption(), 'UdenTekst');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_FieldCaption_OptionNoCaption()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(Opt), 'Valgfelt');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_FieldCaption_EnumNoCaption()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(St), 'Opregning');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_FieldRefName_NoCaption()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        Check(RR.Field(2).Name(), 'NoCap');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_FieldCaption_NoCaption()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1033);
        Check(Row.FieldCaption(NoCap), 'NoCap');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_FieldCaption_NoCaptionNoUnit()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(NoUnit), 'NoUnit');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_De_FieldCaption_NoCaption()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1031);
        Check(Row.FieldCaption(NoCap), 'NoCap');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_FieldCaption_ExtensionFieldNoCaption()
    var
        Base: Record "NB TC Base";
    begin
        GlobalLanguage(1030);
        Check(Base.FieldCaption(ExtNoCap), 'ExtNoCap');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Format_OptionField()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        Check(Format(Row.Opt), 'Bogført');
        Check(Format(Row.Opt, 0, 2), '1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Format_FieldRefValue()
    var
        Row: Record "NB TC Row";
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        Check(Format(RR.Field(3).Value), 'Bogført');
        Check(Format(RR.Field(3).Value, 0, 9), '1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Format_VariantOfFieldRefValue()
    var
        Row: Record "NB TC Row";
        RR: RecordRef;
        V: Variant;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        V := RR.Field(3).Value;
        Check(Format(V), 'Bogført');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Format_VariantOfField()
    var
        Row: Record "NB TC Row";
        V: Variant;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        V := Row.Opt;
        Check(Format(V), 'Bogført');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_FieldRef_OptionCaption()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        Check(RR.Field(3).OptionCaption(), 'Kladde,Bogført');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_Format_FieldRefValue()
    var
        Row: Record "NB TC Row";
        RR: RecordRef;
    begin
        GlobalLanguage(1033);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        Check(Format(RR.Field(3).Value), 'Posted Cap');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_LongerByThree()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1030);
        Check(L.Cut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_LongerByOne()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1030);
        Check(L.CutByOne(), 'Mnopqr');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_Exact()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1030);
        Check(L.Exact(), 'Stuvwx');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_Shorter()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1030);
        Check(L.ShortText(), 'Kort');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_Label_LongerByOne()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1033);
        Check(L.CutByOne(), 'Ov');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Label_NoMaxLength()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1030);
        Check(L.NoMax(), 'Langtekst');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_MaxWidthMissing()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:149-169
        GlobalLanguage(1030);
        Check(L.MissingWidth(), 'Abcdef');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_MaxWidthSmaller()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:171-191
        GlobalLanguage(1030);
        Check(L.OtherWidth(), 'Abcdef');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_MaxWidthLarger()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:193-213
        GlobalLanguage(1030);
        Check(L.LargeWidth(), 'Abcdef');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_LocalLongerByThree()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:215-235
        GlobalLanguage(1030);
        Check(L.LocalCut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_TableLabelLongerByThree()
    var
        Row: Record "NB TC Row";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:237-257
        GlobalLanguage(1030);
        Check(Row.TableCut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_PageWithSourceTableLongerByThree()
    var
        P: Page "NB TC Page";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_CardPageWithSourceTable
        GlobalLanguage(1030);
        Check(P.PageCut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_PageNoSourceTableLongerByThree()
    var
        P: Page "NB TC Plain Page";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:259-279
        GlobalLanguage(1030);
        Check(P.PlainPageCut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_NonBmpTarget()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1880 LabelMaxLengthShapesDa.al:281-307: cut at 3 UTF-16 units, the high half of U+1F600 kept.
        GlobalLanguage(1030);
        Check(Units(L.NonBmp()), '65,98,55357,|3');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_NonBmpMaxWidthMissing()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_TableLabelNonBmpTarget, LabelGen_TableLabelWithoutMaxWidth
        GlobalLanguage(1030);
        Check(Units(L.NonBmpNoWidth()), '65,98,55357,|3');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_NonBmpCharsEqualMaxLength()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_CountThreeCharsFourUnits
        GlobalLanguage(1030);
        Check(Units(L.NonBmpShort()), '65,98,55357,|3');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_LocalMaxWidthMissing()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_LocalLabelWithoutMaxWidth
        GlobalLanguage(1030);
        Check(L.LocalNoWidth(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_LocalOfLocalProcedure()
    var
        L: Codeunit "NB TC Labels";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_LocalOfLocalProcedure
        GlobalLanguage(1030);
        Check(L.LocalProcCutText(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_TableMaxWidthMissing()
    var
        Row: Record "NB TC Row";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_TableLabelWithoutMaxWidth
        GlobalLanguage(1030);
        Check(Row.TableNoWidth(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_TemporaryTableLabel()
    var
        Row: Record "NB TC Temp Row";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_TemporaryTableGlobal
        GlobalLanguage(1030);
        Check(Row.TempCut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_CardPartPageLabel()
    var
        P: Page "NB TC Part Page";
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_CardPartPage
        GlobalLanguage(1030);
        Check(P.PartPageCut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Label_TestCodeunitMaxWidthMissing()
    begin
        // corpus PR 1896 LabelMaxLengthGeneralDa.al LabelGen_TestCodeunitGlobal
        GlobalLanguage(1030);
        Check(TestNoWidthLbl, 'Abcdef');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_De_Label_LongerByThree()
    var
        L: Codeunit "NB TC Labels";
    begin
        GlobalLanguage(1031);
        Check(L.Cut(), 'Abc');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_CaptionML_EnuAndDan()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(MLField), 'ML Felt');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_CaptionML_EnuAndDan_FieldRef()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        Check(RR.Field(4).Caption(), 'ML Felt');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_CaptionML_EnuOnly()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(MLEnuOnly), 'ML Enu Only');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_CaptionML_DeuOnly()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(MLDeuOnly), 'MLDeuOnly');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Enum_FieldRefOptionCaption()
    var
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        Check(RR.Field(7).OptionCaption(), 'Lav,Høj');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Enum_GetEnumValueCaption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        FR := RR.Field(7);
        Check(FR.GetEnumValueCaption(2) + '|' + FR.GetEnumValueCaption(1) + '|' + FR.GetEnumValueCaption(3), 'Høj|Lav|');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Enum_GetEnumValueCaptionFromOrdinal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        FR := RR.Field(7);
        Check(FR.GetEnumValueCaptionFromOrdinalValue(1) + '|' + FR.GetEnumValueCaptionFromOrdinalValue(0) + '|' + FR.GetEnumValueCaptionFromOrdinalValue(5), 'Høj|Lav|5');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_SourceCaption()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Posted Cap');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '0|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_MemberName()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Posted');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_Ordinal()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, '1');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_LowercaseName()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'posted');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_SourceCaptionFirst()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Draft Cap');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '0|0');
        GlobalLanguage(1033);
    end;

}


// Cells main and head answer the same, apart so the refusals of main above do not mark them as run after a refusal.
codeunit 50507 "NB TC Same Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure En_CaptionML_DeuOnly()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1033);
        Check(Row.FieldCaption(MLDeuOnly), 'MLDeuOnly');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Enum_FormatVariable()
    var
        K: Enum "NB TC Kind";
    begin
        GlobalLanguage(1030);
        K := K::High;
        Check(Format(K), 'Høj');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_Enum_GetEnumValueCaption()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        GlobalLanguage(1033);
        RR.Open(Database::"NB TC Row");
        FR := RR.Field(7);
        Check(FR.GetEnumValueCaption(2), 'High Cap');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_TranslatedCaption()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Bogført');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_LowercaseTranslated()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'bogført');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Da_Evaluate_TranslatedFirst()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Kladde');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_Evaluate_SourceCaption()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1033);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Posted Cap');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure En_Evaluate_TranslatedCaption()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1033);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Bogført');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '0|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_De_FieldRefValue()
    var
        Row: Record "NB TC Row";
        RR: RecordRef;
    begin
        GlobalLanguage(1031);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        Check(Format(RR.Field(3).Value), 'Posted Cap');
    end;

    // Readers of FieldRef.Value under 1030 that corpus PR 1862 does not measure: main's answer (the member name) stays.
    [Test]
    procedure Nb_Da_StrSubstNo_FieldRefValue()
    var
        Row: Record "NB TC Row";
        RR: RecordRef;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        Check(StrSubstNo('%1', RR.Field(3).Value), 'Posted');
    end;

    [Test]
    procedure Nb_Da_TextAssign_VariantOfFieldRefValue()
    var
        Row: Record "NB TC Row";
        RR: RecordRef;
        V: Variant;
        T: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        V := RR.Field(3).Value;
        T := Format(V, 0, '<Text>');
        Check(T, 'Posted');
    end;

    [Test]
    procedure Nb_Da_QueryColumnCaption_NoCaption()
    var
        Q: Query "NB TC Query";
    begin
        GlobalLanguage(1030);
        Check(Q.ColumnCaption(Q.NoCap), 'NoCap');
    end;
}


// Nb_ shapes the head refuses (main's answer), apart so their refusals do not mark the tests above as run after a refusal.
codeunit 50506 "NB TC Refused Tests"
{
    Subtype = Test;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        GlobalLanguage(1033);
        if Actual <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure Nb_Da_CaptionML_WithUnit()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Check(Row.FieldCaption(MLWithUnit), 'ML Enhed');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Enum_GetEnumValueName()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        GlobalLanguage(1030);
        RR.Open(Database::"NB TC Row");
        FR := RR.Field(7);
        Check(FR.GetEnumValueName(2), 'High');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Evaluate_UnknownText()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Nonsense');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '0|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Evaluate_SourceCaptionResultUnused()
    var
        Row: Record "NB TC Row";
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        asserterror Evaluate(Row.Opt, 'Posted Cap');
        Check(Format(Row.Opt, 0, 2), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Evaluate_BlankText()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        Ok := Evaluate(Row.Opt, '');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Evaluate_FormatNine()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, 'Posted', 9);
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|1');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Nb_Da_Evaluate_OrdinalOutOfRange()
    var
        Row: Record "NB TC Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Draft;
        Ok := Evaluate(Row.Opt, '5');
        Check(Format(Ok, 0, 2) + '|' + Format(Row.Opt, 0, 2), '1|5');
    end;

    [Test]
    procedure Nb_Da_QueryColumnCaption_CaptionML()
    var
        Q: Query "NB TC Query";
    begin
        GlobalLanguage(1030);
        Check(Q.ColumnCaption(Q.MLField), 'ML Felt');
    end;
}
