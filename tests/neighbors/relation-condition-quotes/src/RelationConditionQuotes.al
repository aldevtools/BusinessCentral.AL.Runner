table 77300 "NB RCQ Target"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { } }
}

table 77301 "NB RCQ Source"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; NotTwo; Code[20]) { TableRelation = if (NotTwo = filter(<> '''''''''''''')) "NB RCQ Target".Code; }
        field(3; NotBlank; Code[20]) { TableRelation = if (NotBlank = filter(<> '''''')) "NB RCQ Target".Code; }
        field(4; OnText; Text[20]) { TableRelation = if (OnText = filter(<> '''''''''''''')) "NB RCQ Target".Code; }
        field(5; MixedText; Code[20]) { TableRelation = if (MixedText = filter(<> 'A''''B')) "NB RCQ Target".Code; }
        field(6; Plain; Code[20]) { TableRelation = if (Plain = filter(<> 'A')) "NB RCQ Target".Code; }
        field(7; Equal; Code[20]) { TableRelation = if (Equal = filter('''''''''''''')) "NB RCQ Target".Code; }
        field(8; TwoTerms; Code[20]) { TableRelation = if (TwoTerms = filter(<> '''''''''''''' & <> 'A')) "NB RCQ Target".Code; }
        field(9; OwnConst; Code[20]) { TableRelation = if (OwnConst = const('A')) "NB RCQ Target".Code; }
        field(10; OwnFilter; Code[20]) { TableRelation = if (OwnFilter = filter(<> 'A')) "NB RCQ Target".Code; }
        field(11; Kind; Code[20]) { }
        field(12; OtherFilter; Code[20]) { TableRelation = if (Kind = filter(<> 'A')) "NB RCQ Target".Code; }
        field(13; OwnText; Text[20]) { TableRelation = if (OwnText = filter(<> 'A')) "NB RCQ Target".Code; }
        field(14; TwoConds; Code[20]) { TableRelation = if (TwoConds = filter(<> 'A'), Kind = filter(<> 'Z')) "NB RCQ Target".Code; }
        field(15; OtherQuote; Code[20]) { TableRelation = if (Kind = filter(<> '''''''''''''')) "NB RCQ Target".Code; }
        field(16; ElseQuote; Code[20]) { TableRelation = if (ElseQuote = filter(<> '''''''''''''')) "NB RCQ Target".Code else "NB RCQ Other".Code; }
        field(17; Flow; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NB RCQ Target".Code where(Code = const('A'))); TableRelation = if (Flow = filter(<> 'A')) "NB RCQ Target".Code; }
        field(18; ElseEqual; Code[20]) { TableRelation = if (ElseEqual = filter('''''''''''''')) "NB RCQ Target".Code else "NB RCQ Other".Code; }
    }
    keys { key(PK; PK) { } }
}

table 77303 "NB RCQ Other"
{
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { } }
}

codeunit 77302 "NB RCQ Tests"
{
    Subtype = Test;

    [Test]
    procedure NotTwo_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(NotTwo, '''''');
    end;

    [Test]
    procedure NotTwo_OtherValue()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(NotTwo, 'X');
    end;

    [Test]
    procedure NotTwo_Blank()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(NotTwo, '');
    end;

    [Test]
    procedure NotBlank_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(NotBlank, '''''');
    end;

    [Test]
    procedure Text_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(OnText, '''''');
    end;

    [Test]
    procedure Mixed_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(MixedText, '''''');
    end;

    [Test]
    procedure Mixed_OtherValue()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(MixedText, 'A''B');
    end;

    [Test]
    procedure Plain_Excluded()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(Plain, 'A');
    end;

    [Test]
    procedure Equal_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(Equal, '''''');
    end;

    [Test]
    procedure TwoTerms_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(TwoTerms, '''''');
    end;

    [Test]
    procedure Rename_RowHoldingTwoQuotes()
    var
        Source: Record "NB RCQ Source";
        Target: Record "NB RCQ Target";
    begin
        Target.Code := '''''';
        Target.Insert();
        Source.PK := 'R';
        Source.NotTwo := '''''';
        Source.Insert();
        Target.Rename('NEW');
        Source.Get('R');
        if Source.NotTwo <> '''''' then
            Error('followed: %1', Source.NotTwo);
    end;

    [Test]
    procedure OwnConst_NotStored()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(OwnConst, 'A');
    end;

    [Test]
    procedure OwnFilter_Excluded()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(OwnFilter, 'A');
    end;

    [Test]
    procedure OwnFilter_Other()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(OwnFilter, 'X');
    end;

    [Test]
    procedure OwnFilter_FromOtherToExcluded()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.OwnFilter := 'B';
        Source.Validate(OwnFilter, 'A');
    end;

    [Test]
    procedure OtherFilter_Checked()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(OtherFilter, 'X');
    end;

    [Test]
    procedure OwnText_Excluded()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(OwnText, 'A');
    end;

    [Test]
    procedure TwoConds_Excluded()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(TwoConds, 'A');
    end;

    [Test]
    procedure OtherQuote_KindTwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Kind := '''''';
        Source.Validate(OtherQuote, 'X');
    end;

    [Test]
    procedure NotTwo_BlankHoldingTwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.NotTwo := '''''';
        Source.Validate(NotTwo, '');
    end;

    [Test]
    procedure NotTwo_HeldSixQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.NotTwo := '''''''''''''';
        Source.Validate(NotTwo, 'X');
    end;

    [Test]
    procedure OwnFilter_FieldRefValidate()
    var
        Source: Record "NB RCQ Source";
        Ref: RecordRef;
        FieldOfRef: FieldRef;
    begin
        Ref.GetTable(Source);
        FieldOfRef := Ref.Field(10);
        FieldOfRef.Validate('A');
    end;

    [Test]
    procedure NotBlank_FieldRefValidate()
    var
        Source: Record "NB RCQ Source";
        Ref: RecordRef;
        FieldOfRef: FieldRef;
    begin
        Ref.GetTable(Source);
        FieldOfRef := Ref.Field(3);
        FieldOfRef.Validate('X');
    end;

    [Test]
    procedure NotTwo_RecordRelation()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.NotTwo := '''''';
        if Source.Relation(NotTwo) <> Database::"NB RCQ Target" then
            Error('relation: %1', Source.Relation(NotTwo));
    end;

    [Test]
    procedure NotTwo_FieldRefRelation()
    var
        Source: Record "NB RCQ Source";
        Ref: RecordRef;
    begin
        Source.NotTwo := '''''';
        Ref.GetTable(Source);
        if Ref.Field(2).Relation() <> Database::"NB RCQ Target" then
            Error('relation: %1', Ref.Field(2).Relation());
    end;

    [Test]
    procedure ElseQuote_SixQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(ElseQuote, '''''''''''''');
    end;

    [Test]
    procedure NotTwo_HeldTwoQuotesNoArgument()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.NotTwo := '''''';
        Source.Validate(NotTwo);
    end;

    [Test]
    procedure Flow_Validate()
    var
        Source: Record "NB RCQ Source";
        Target: Record "NB RCQ Target";
    begin
        Target.Code := 'A';
        Target.Insert();
        Source.Validate(Flow, 'X');
    end;

    [Test]
    procedure ElseEqual_TwoQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(ElseEqual, '''''');
    end;

    [Test]
    procedure TwoTerms_SixQuotes()
    var
        Source: Record "NB RCQ Source";
    begin
        Source.Validate(TwoTerms, '''''''''''''');
    end;
}
