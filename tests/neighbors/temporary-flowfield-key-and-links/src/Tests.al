codeunit 50102 "TFK Tests"
{
    Subtype = Test;

    local procedure Seed(var T: Record "TFK Row" temporary)
    var
        R: Record "TFK Row";
        A: Record "TFK Amt";
        I: Integer;
    begin
        R.DeleteAll();
        A.DeleteAll();
        T.Reset();
        T.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I;
            R.Grp := 4 - I;
            R.Insert();
            T := R;
            T.Insert();
            A."Entry No." := I;
            A."Row Id" := I;
            A.Amt := 10 - I;
            A.Insert();
        end;
    end;

    local procedure Order(var T: Record "TFK Row" temporary) O: Text
    begin
        if T.FindSet() then
            repeat
                O += Format(T.Id);
            until T.Next() = 0;
    end;

    local procedure Say(Answer: Boolean; var T: Record "TFK Row" temporary)
    begin
        Error('%1 %2 %3', Answer, T.CurrentKey(), Order(T));
    end;

    [Test]
    procedure Temp_Sum_AnswerUsed()
    var
        T: Record "TFK Row" temporary;
        Ok: Boolean;
    begin
        Seed(T);
        Ok := T.SetCurrentKey(SumF);
        Say(Ok, T);
    end;

    [Test]
    procedure Temp_NegatedSum_AnswerUsed()
    var
        T: Record "TFK Row" temporary;
        Ok: Boolean;
    begin
        Seed(T);
        Ok := T.SetCurrentKey(NegSum);
        Say(Ok, T);
    end;

    [Test]
    procedure Temp_StoredKey_AfterRefusedFlowFieldKey()
    var
        T: Record "TFK Row" temporary;
        Ok: Boolean;
    begin
        Seed(T);
        Ok := T.SetCurrentKey(Grp);
        Ok := T.SetCurrentKey(SumF);
        Say(Ok, T);
    end;

    [Test]
    procedure Temp_ConstantFlowField_Alone()
    var
        T: Record "TFK Row" temporary;
        Ok: Boolean;
    begin
        Seed(T);
        Ok := T.SetCurrentKey(AllLines);
        Say(Ok, T);
    end;

    [Test]
    procedure Temp_SetView_Sorting()
    var
        T: Record "TFK Row" temporary;
    begin
        Seed(T);
        T.SetView('SORTING(SumF)');
        Say(true, T);
    end;

    [Test]
    procedure Stored_Sum_AnswerUsed()
    var
        T: Record "TFK Row" temporary;
        R: Record "TFK Row";
        Ok: Boolean;
        O: Text;
    begin
        Seed(T);
        Ok := R.SetCurrentKey(SumF);
        if R.FindSet() then
            repeat
                O += Format(R.Id);
            until R.Next() = 0;
        Error('%1 %2 %3', Ok, R.CurrentKey(), O);
    end;
}

codeunit 50110 "TFK Test Own 1"
{
    Subtype = Test;

    local procedure Seed(var T: Record "TFK Row" temporary)
    var
        R: Record "TFK Row";
        A: Record "TFK Amt";
        I: Integer;
    begin
        R.DeleteAll();
        A.DeleteAll();
        T.Reset();
        T.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I;
            R.Grp := 4 - I;
            R.Insert();
            T := R;
            T.Insert();
            A."Entry No." := I;
            A."Row Id" := I;
            A.Amt := 10 - I;
            A.Insert();
        end;
    end;

    local procedure Order(var T: Record "TFK Row" temporary) O: Text
    begin
        if T.FindSet() then
            repeat
                O += Format(T.Id);
            until T.Next() = 0;
    end;

    local procedure Say(Answer: Boolean; var T: Record "TFK Row" temporary)
    begin
        Error('%1 %2 %3', Answer, T.CurrentKey(), Order(T));
    end;

    [Test]
    procedure Temp_Max_Statement()
    var
        T: Record "TFK Row" temporary;
    begin
        Seed(T);
        T.SetCurrentKey(MaxF);
        Say(true, T);
    end;
}

codeunit 50111 "TFK Test Own 2"
{
    Subtype = Test;

    local procedure Seed(var T: Record "TFK Row" temporary)
    var
        R: Record "TFK Row";
        A: Record "TFK Amt";
        I: Integer;
    begin
        R.DeleteAll();
        A.DeleteAll();
        T.Reset();
        T.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I;
            R.Grp := 4 - I;
            R.Insert();
            T := R;
            T.Insert();
            A."Entry No." := I;
            A."Row Id" := I;
            A.Amt := 10 - I;
            A.Insert();
        end;
    end;

    local procedure Order(var T: Record "TFK Row" temporary) O: Text
    begin
        if T.FindSet() then
            repeat
                O += Format(T.Id);
            until T.Next() = 0;
    end;

    local procedure Say(Answer: Boolean; var T: Record "TFK Row" temporary)
    begin
        Error('%1 %2 %3', Answer, T.CurrentKey(), Order(T));
    end;

    [Test]
    procedure Temp_StoredThenSum_AnswerUsed()
    var
        T: Record "TFK Row" temporary;
        Ok: Boolean;
    begin
        Seed(T);
        Ok := T.SetCurrentKey(Grp, SumF);
        Say(Ok, T);
    end;
}

codeunit 50112 "TFK Test Own 3"
{
    Subtype = Test;

    local procedure Seed(var T: Record "TFK Row" temporary)
    var
        R: Record "TFK Row";
        A: Record "TFK Amt";
        I: Integer;
    begin
        R.DeleteAll();
        A.DeleteAll();
        T.Reset();
        T.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I;
            R.Grp := 4 - I;
            R.Insert();
            T := R;
            T.Insert();
            A."Entry No." := I;
            A."Row Id" := I;
            A.Amt := 10 - I;
            A.Insert();
        end;
    end;

    local procedure Order(var T: Record "TFK Row" temporary) O: Text
    begin
        if T.FindSet() then
            repeat
                O += Format(T.Id);
            until T.Next() = 0;
    end;

    local procedure Say(Answer: Boolean; var T: Record "TFK Row" temporary)
    begin
        Error('%1 %2 %3', Answer, T.CurrentKey(), Order(T));
    end;

    [Test]
    procedure Temp_TwoFlowFields_Statement()
    var
        T: Record "TFK Row" temporary;
    begin
        Seed(T);
        T.SetCurrentKey(SumF, Lines);
        Say(true, T);
    end;
}
