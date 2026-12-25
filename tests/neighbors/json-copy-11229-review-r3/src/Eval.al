codeunit 50100 "RT Eval"
{
    Subtype = Test;

    var
        GlobalArray: JsonArray;

    [Test]
    procedure Evaluate_Contained_OneName()
    var
        A: JsonArray;
        R: JsonObject;
    begin
        R.Add('a', A);
        Evaluate(A, '[1]');
        Check(A);
    end;

    [Test]
    procedure Evaluate_Contained_Global()
    var
        R: JsonObject;
    begin
        R.Add('a', GlobalArray);
        Evaluate(GlobalArray, '[1]');
        Check(GlobalArray);
    end;

    [Test]
    procedure Evaluate_Contained_ArrayElement()
    var
        A: array[1] of JsonArray;
        R: JsonObject;
    begin
        R.Add('a', A[1]);
        Evaluate(A[1], '[1]');
        Check(A[1]);
    end;

    [Test]
    procedure Evaluate_Contained_VarParameter()
    var
        A: JsonArray;
        R: JsonObject;
    begin
        R.Add('a', A);
        EvaluateIn(A);
        Check(A);
    end;

    [Test]
    procedure Evaluate_Contained_TwoNames()
    var
        A: JsonArray;
        Same: JsonArray;
        R: JsonObject;
    begin
        R.Add('a', A);
        Same := A;
        Evaluate(A, '[1]');
        Check(A);
    end;

    local procedure EvaluateIn(var A: JsonArray)
    begin
        Evaluate(A, '[1]');
    end;

    local procedure Check(A: JsonArray)
    begin
        if Format(A) <> '[1]' then
            Error('read %1', Format(A));
    end;
}
