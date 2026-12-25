table 50940 "NEB Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[100]) { } field(3; Data; Blob) { } field(4; Size; BigInteger) { } }
    keys { key(PK; Id) { } }
}
report 50941 "NEB Word"
{
    UsageCategory = None; DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "NEB Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'NebWord.docx'; } }
}
codeunit 50942 "NEB Keep"
{
    SingleInstance = true;
    var Kept: Text; KeptShort: Text[100];
    procedure PutShort(T: Text[100]) begin KeptShort := T; end;
    procedure GetShort(): Text[100] begin exit(KeptShort); end;
    procedure Put(T: Text) begin Kept := T; end;
    procedure Get(): Text begin exit(Kept); end;
}
page 50943 "NEB Card"
{
    PageType = Card;
    SourceTable = "NEB Row";
    layout { area(Content) {
        group(G)
        {
            field(Plain; BodyTxt) { ApplicationArea = All; Caption = 'c'; ToolTip = 't'; }
            field(Multi; BodyTxt) { ApplicationArea = All; MultiLine = true; }
            field(Rich; BodyTxt) { ApplicationArea = All; MultiLine = true; ExtendedDatatype = RichContent; }
            field(Sized; ShortTxt) { ApplicationArea = All; }
            field(FromTable; Rec.Note) { ApplicationArea = All; }
            field(VisExprNo; BodyTxt) { ApplicationArea = All; Visible = Flag; }
            field(HiddenLiteral; BodyTxt) { ApplicationArea = All; Visible = false; }
            field(HideYes; BodyTxt) { ApplicationArea = All; HideValue = true; }
            field(Masked; BodyTxt) { ApplicationArea = All; ExtendedDatatype = Masked; }
            field(Wide; BodyTxt) { ApplicationArea = All; Width = 10; }
            field(Styled; BodyTxt) { ApplicationArea = All; Style = Strong; }
            field(MaskedLong; LongTxt) { ApplicationArea = All; MultiLine = true; ExtendedDatatype = Masked; }
            field(Phone; BodyTxt) { ApplicationArea = All; ExtendedDatatype = PhoneNo; }
            field(Element; Parts[1]) { ApplicationArea = All; }
            field(FromCall; Whole()) { ApplicationArea = All; }
            field(Expression; BodyTxt + '') { ApplicationArea = All; }
            field(Copied; CopyStr(BodyTxt, 1, 50)) { ApplicationArea = All; }
        }
        group(Hidden) { Visible = false; field(InHidden; BodyTxt) { ApplicationArea = All; } }
    } }
    trigger OnOpenPage() var K: Codeunit "NEB Keep"; i: Integer; begin BodyTxt := K.Get(); Parts[1] := K.Get(); ShortTxt := K.GetShort(); for i := 1 to 10 do LongTxt += K.Get(); end;
    local procedure Whole(): Text begin exit(BodyTxt); end;
    var Parts: array[2] of Text; LongTxt: Text; BodyTxt: Text; ShortTxt: Text[100]; Flag: Boolean;
}
page 50946 "NEB No Type"
{
    layout { area(Content) { field(Plain; BodyTxt) { ApplicationArea = All; } } }
    trigger OnOpenPage() var K: Codeunit "NEB Keep"; begin BodyTxt := K.Get(); end;
    var BodyTxt: Text;
}
report 50945 "NEB Req"
{
    UsageCategory = None; ProcessingOnly = true;
    requestpage { layout { area(Content) { field(Plain; BodyTxt) { ApplicationArea = All; } } }
        trigger OnOpenPage() var K: Codeunit "NEB Keep"; begin BodyTxt := K.Get(); end; }
    var BodyTxt: Text;
}
codeunit 50944 "NEB Tests"
{
    Subtype = Test;

    local procedure Ch(Code: Integer): Text var C: Text[1]; begin C := '.'; C[1] := Code; exit(C); end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('<%1>', Actual.Replace(Ch(13), 'R').Replace(Ch(10), 'N'));
    end;

    local procedure Open(var P: TestPage "NEB Card"; Value: Text)
    var R: Record "NEB Row"; K: Codeunit "NEB Keep";
    begin
        R.DeleteAll(); R.Id := 1; R.Note := CopyStr(Value, 1, 100); R.Insert();
        K.Put(Value);
        K.PutShort(CopyStr(Value, 1, 100));
        P.OpenEdit();
    end;

    // A rendered body: no CopyStr, which refuses it.
    local procedure OpenBody(var P: TestPage "NEB Card"; Value: Text)
    var R: Record "NEB Row"; K: Codeunit "NEB Keep";
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        K.Put(Value);
        K.PutShort('');
        P.OpenEdit();
    end;

    local procedure Body(): Text
    var R: Record "NEB Row"; Tmp: Record "NEB Row" temporary; Out: OutStream; I: InStream; T: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NEB Word", '', ReportFormat::Html, Out);
        Tmp.Insert();
        Tmp.Data.CreateInStream(I);
        I.Read(T);
        exit(T);
    end;

    local procedure Saved(var Tmp: Record "NEB Row" temporary; var I: InStream)
    var R: Record "NEB Row"; Out: OutStream;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NEB Word", '', ReportFormat::Html, Out);
        Tmp.Insert();
        Tmp.Data.CreateInStream(I);
    end;
    [Test] procedure Breaks_CrLf() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(13) + Ch(10) + 'zz'); Same(P.Plain.Value(), 'abc zz'); end;
    [Test] procedure Breaks_NoPageType() var K: Codeunit "NEB Keep"; P: TestPage "NEB No Type"; begin K.Put('abc' + Ch(10) + 'zz'); P.OpenView(); Same(P.Plain.Value(), 'abc zz'); P.Plain.AssertEquals('abc zz'); end;
    [Test] procedure Breaks_Lf() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Plain.Value(), 'abc zz'); end;
    [Test] procedure Breaks_Cr() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(13) + 'zz'); Same(P.Plain.Value(), 'abc zz'); end;
    [Test] procedure Breaks_CrLfTwice() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(13) + Ch(10) + Ch(13) + Ch(10) + 'zz'); Same(P.Plain.Value(), 'abc zz'); end;
    [Test] procedure Breaks_LfCr() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + Ch(13) + 'zz'); Same(P.Plain.Value(), 'abc zz'); end;
    [Test] procedure Breaks_AtStart() var P: TestPage "NEB Card"; begin Open(P, Ch(13) + Ch(10) + 'abc'); Same(P.Plain.Value(), ' abc'); end;
    [Test] procedure Breaks_AtEnd() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(13) + Ch(10)); Same(P.Plain.Value(), 'abc '); end;
    [Test] procedure Kept_Tab() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(9) + 'zz'); Same(P.Plain.Value(), 'abc' + Ch(9) + 'zz'); end;
    [Test] procedure Kept_Multi() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Multi.Value(), 'abc' + Ch(10) + 'zz'); end;
    [Test] procedure Kept_Rich() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Rich.Value(), 'abc' + Ch(10) + 'zz'); end;
    [Test] procedure Breaks_Sized() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Sized.Value(), 'abc zz'); end;
    [Test] procedure Breaks_FromTable() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.FromTable.Value(), 'abc zz'); end;
    [Test] procedure Breaks_Element() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Element.Value(), 'abc zz'); end;
    [Test] procedure Breaks_Call() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.FromCall.Value(), 'abc zz'); end;
    [Test] procedure Breaks_Width() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Wide.Value(), 'abc zz'); end;
    [Test] procedure Kept_Expression() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Expression.Value(), 'abc' + Ch(10) + 'zz'); end;
    [Test] procedure Kept_Copied() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); Same(P.Copied.Value(), 'abc' + Ch(10) + 'zz'); end;
    [Test] procedure Breaks_AssertEquals() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); P.Plain.AssertEquals('abc zz'); end;
    [Test] procedure Breaks_AssertEqualsRaw() var P: TestPage "NEB Card"; begin Open(P, 'abc' + Ch(10) + 'zz'); asserterror P.Plain.AssertEquals('abc' + Ch(10) + 'zz'); end;
    [Test] [HandlerFunctions('ReqBreaks')] procedure Breaks_RequestPage() var K: Codeunit "NEB Keep"; R: Report "NEB Req"; begin K.Put('abc' + Ch(10) + 'zz'); R.RunModal(); end;
    [Test] [HandlerFunctions('ReqBody')] procedure Body_RequestPage() var K: Codeunit "NEB Keep"; R: Report "NEB Req"; T: Text; begin T := Body(); K.Put(T); R.RunModal(); end;
    [RequestPageHandler] procedure ReqBreaks(var P: TestRequestPage "NEB Req") begin Same(P.Plain.Value(), 'abc zz'); P.Cancel().Invoke(); end;
    [RequestPageHandler] procedure ReqBody(var P: TestRequestPage "NEB Req") begin if P.Plain.Value() = '' then Error('empty'); P.Cancel().Invoke(); end;
    [Test] procedure Size_CopyLe() var Tmp: Record "NEB Row" temporary; I: InStream; A: BigInteger; B: BigInteger; begin Saved(Tmp, I); A := I.Length(); B := A; if (A <= B) <> true then Error('other'); end;
    [Test] procedure Size_CopyLt() var Tmp: Record "NEB Row" temporary; I: InStream; A: BigInteger; B: BigInteger; begin Saved(Tmp, I); A := I.Length(); B := A; if (A < B) <> false then Error('other'); end;
    [Test] procedure Body_Plain() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); if P.Plain.Value() = '' then Error('empty'); end;
    [Test] procedure Body_Multi() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); if P.Multi.Value() = '' then Error('empty'); end;
    [Test] procedure Body_Rich() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); if P.Rich.Value() = '' then Error('empty'); end;
    [Test] procedure Body_VisExprNo() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); if P.VisExprNo.Value() = '' then Error('empty'); end;
    [Test] procedure Body_HideValue() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); Same(P.HideYes.Value(), ''); end;
    [Test] procedure Body_Masked() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); if StrLen(P.Masked.Value()) <> 10 then Error('length'); end;
    [Test] procedure Body_MaskedLong() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); if StrLen(P.MaskedLong.Value()) <> 10 then Error('length'); end;
    [Test] procedure Body_HiddenLiteral() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); asserterror T := P.HiddenLiteral.Value(); Same(GetLastErrorCode(), 'TestFieldNotFound'); end;
    [Test] procedure Body_InHidden() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); asserterror T := P.InHidden.Value(); Same(GetLastErrorCode(), 'TestFieldNotFound'); end;
    [Test] procedure Format_Variant0() var B: Text; V: Variant; begin B := Body(); V := B; if Format(V, 0, 0) = '' then Error('empty'); end;
    [Test] procedure Format_Text0() var B: Text; begin B := Body(); if Format(B, 0, 0) = '' then Error('empty'); end;
    [Test] procedure Format_Variant1() var B: Text; V: Variant; begin B := Body(); V := B; if Format(V, 0, 1) = '' then Error('empty'); end;
    [Test] procedure Format_Text1() var B: Text; begin B := Body(); if Format(B, 0, 1) = '' then Error('empty'); end;
    [Test] procedure Format_Variant2() var B: Text; V: Variant; begin B := Body(); V := B; if Format(V, 0, 2) = '' then Error('empty'); end;
    [Test] procedure Format_Text2() var B: Text; begin B := Body(); if Format(B, 0, 2) = '' then Error('empty'); end;
    [Test] procedure Format_Variant9() var B: Text; V: Variant; begin B := Body(); V := B; if Format(V, 0, 9) = '' then Error('empty'); end;
    [Test] procedure Format_Text9() var B: Text; begin B := Body(); if Format(B, 0, 9) = '' then Error('empty'); end;
    [Test] procedure Format_Variant_NotEmpty() var B: Text; V: Variant; begin B := Body(); V := B; if Format(V, 0, 2) = '' then Error('empty'); end;
    [Test] procedure Size_Lt1() var Tmp: Record "NEB Row" temporary; I: InStream; begin Saved(Tmp, I); if (I.Length() < 1) <> false then Error('other'); end;
    [Test] procedure Size_Ge1() var Tmp: Record "NEB Row" temporary; I: InStream; begin Saved(Tmp, I); if (I.Length() >= 1) <> true then Error('other'); end;
    [Test] procedure Size_Gt0() var Tmp: Record "NEB Row" temporary; I: InStream; begin Saved(Tmp, I); if (I.Length() > 0) <> true then Error('other'); end;
    [Test] procedure Size_StoredCompare() var Tmp: Record "NEB Row" temporary; I: InStream; R: Record "NEB Row"; begin Saved(Tmp, I); R.DeleteAll(); R.Id := 2; R.Size := I.Length(); R.Insert(); R.Get(2); if R.Size <> R.Size then Error('other'); if R.Size < 1 then Error('small'); end;

    // The refused neighbors come last: a test after a refused one is flagged.
    [Test] procedure Body_Unmeasured_Width() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); T := P.Wide.Value(); end;
    [Test] procedure Body_Unmeasured_Style() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); T := P.Styled.Value(); end;
    [Test] procedure Body_Unmeasured_Phone() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); T := P.Phone.Value(); end;
    [Test] procedure Body_Unmeasured_AssertEquals() var P: TestPage "NEB Card"; T: Text; begin T := Body(); OpenBody(P, T); P.Plain.AssertEquals('x'); end;
    [Test] procedure Format_Unmeasured_Number3() var B: Text; V: Variant; begin B := Body(); V := B; B := Format(V, 0, 3); end;
    [Test] procedure Format_Unmeasured_Length() var B: Text; V: Variant; begin B := Body(); V := B; B := Format(V, 10, 0); end;
    [Test] procedure Size_Unmeasured_EqSelf() var Tmp: Record "NEB Row" temporary; I: InStream; begin Saved(Tmp, I); if (I.Length() = I.Length()) <> true then Error('other'); end;
    [Test] procedure Size_Unmeasured_LtSelf() var Tmp: Record "NEB Row" temporary; I: InStream; begin Saved(Tmp, I); if (I.Length() < I.Length()) <> false then Error('other'); end;
    [Test] procedure Size_Unmeasured_Lt2() var Tmp: Record "NEB Row" temporary; I: InStream; begin Saved(Tmp, I); if I.Length() < 2 then Error('small'); end;
    [Test] procedure Size_Unmeasured_TwoStreams() var Tmp: Record "NEB Row" temporary; I: InStream; Tmp2: Record "NEB Row" temporary; J: InStream; begin Saved(Tmp, I); Saved(Tmp2, J); if I.Length() = J.Length() then Error('same'); end;
}
