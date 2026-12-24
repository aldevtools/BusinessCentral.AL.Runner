page 69001 "AS Vars"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(TPlain; TPlain) { }
            field(TPad; TPad) { }
            field(TThousand; TThousand) { }
            field(TWord; TWord) { }
            field(TDigitsWord; TDigitsWord) { }
            field(TDots; TDots) { }
            field(TBool; TBool) { }
            field(TYes; TYes) { }
            field(TBig; TBig) { }
            field(CNum; CNum) { }
            field(I0; I0) { }
            field(I5; I5) { }
            field(INeg; INeg) { }
            field(IHuge; IHuge) { }
            field(L5; L5) { }
            field(D2; D2) { }
            field(D25; D25) { }
            field(DSmallNeg; DSmallNeg) { }
            field(BTrue; BTrue) { }
            field(DateBlank; DateBlank) { }
            field(DateSet; DateSet) { }
            field(TimeSet; TimeSet) { }
            field(DtSet; DtSet) { }
            field(Dur; Dur) { }
            field(Gu; Gu) { }
            field(Ch; Ch) { }
            field(By; By) { }
        }
    }

    var
        TPlain: Text;
        TPad: Text;
        TThousand: Text;
        TWord: Text;
        TDigitsWord: Text;
        TDots: Text;
        TBool: Text;
        TYes: Text;
        TBig: Text;
        CNum: Code[20];
        I0: Integer;
        I5: Integer;
        INeg: Integer;
        IHuge: Integer;
        L5: BigInteger;
        D2: Decimal;
        D25: Decimal;
        DSmallNeg: Decimal;
        BTrue: Boolean;
        DateBlank: Date;
        DateSet: Date;
        TimeSet: Time;
        DtSet: DateTime;
        Dur: Duration;
        Gu: Guid;
        Ch: Char;
        By: Byte;

    trigger OnOpenPage()
    begin
        TPlain := '12';
        TPad := ' 12 ';
        TThousand := '1,000';
        TWord := 'abc';
        TDigitsWord := '12a';
        TDots := '1..2';
        TBool := ' TRUE ';
        TYes := 'yes';
        TBig := '2147483648';
        CNum := '5';
        I0 := 0;
        I5 := 5;
        INeg := -1;
        IHuge := 100000000;
        L5 := 5;
        D2 := 2;
        D25 := 2.5;
        DSmallNeg := -0.4;
        BTrue := true;
        DateBlank := 0D;
        DateSet := DMY2Date(5, 3, 2026);
        TimeSet := 102030T;
        DtSet := CreateDateTime(DMY2Date(5, 3, 2026), 102030T);
        Dur := 3000;
        Gu := '{11111111-2222-3333-4444-555555555555}';
        Ch := 65;
        By := 5;
    end;
}

table 69002 "AS Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
}

page 69003 "AS List"
{
    PageType = List;
    SourceTable = "AS Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
            }
        }
    }
}
