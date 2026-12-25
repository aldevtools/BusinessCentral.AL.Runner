// One name or two names of a Json object whose node is in a container, written while calls with `var` parameters run.

codeunit 50101 "RT Names"
{
    Subtype = Test;

    var
        R: JsonObject; GlobalArray: JsonArray; Same: JsonArray;
        Pub: Codeunit "RT Pub"; Other: Codeunit "RT Other";

    [Test]
    procedure OneReadFrom()
    begin
        Reset();
        Check(OneReadFromResult(), '[1]{"a":[]}');
    end;

    local procedure OneReadFromResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Fill(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneEvaluate()
    begin
        Reset();
        Check(OneEvaluateResult(), '[1]{"a":[]}');
    end;

    local procedure OneEvaluateResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillEvaluate(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneSetValue()
    begin
        Reset();
        Check(OneSetValueResult(), '"m"{"a":"b"}');
    end;

    local procedure OneSetValueResult(): Text
    var V: JsonValue;
    begin
        V.SetValue('b'); R.Add('a', V); SetTo(V);
        exit(Format(V) + Format(R));
    end;
    [Test]
    procedure OneTwoLevels()
    begin
        Reset();
        Check(OneTwoLevelsResult(), '[1]{"a":[]}');
    end;

    local procedure OneTwoLevelsResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillThrough(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneWriteAfterTheCall()
    begin
        Reset();
        Check(OneWriteAfterTheCallResult(), '[1]{"a":[]}');
    end;

    local procedure OneWriteAfterTheCallResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Touch(A); A.ReadFrom('[1]');
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneAsBothParameters()
    begin
        Reset();
        Check(OneAsBothParametersResult(), '[1]{"a":[]}');
    end;

    local procedure OneAsBothParametersResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillFirst(A, A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneGlobal()
    begin
        Reset();
        Check(OneGlobalResult(), '[1]{"a":[]}');
    end;

    local procedure OneGlobalResult(): Text
    begin
        R.Add('a', GlobalArray); Fill(GlobalArray);
        exit(Format(GlobalArray) + Format(R));
    end;
    [Test]
    procedure OneElement()
    begin
        Reset();
        Check(OneElementResult(), '[1]{"a":[]}');
    end;

    local procedure OneElementResult(): Text
    var A: array[2] of JsonArray;
    begin
        R.Add('a', A[2]); Fill(A[2]);
        exit(Format(A[2]) + Format(R));
    end;
    [Test]
    procedure OneElementOfAnArrayParameter()
    begin
        Reset();
        Check(OneElementOfAnArrayParameterResult(), '[1]{"a":[]}');
    end;

    local procedure OneElementOfAnArrayParameterResult(): Text
    var A: array[2] of JsonArray;
    begin
        R.Add('a', A[2]); FillSecond(A);
        exit(Format(A[2]) + Format(R));
    end;
    [Test]
    procedure OneInAnotherCodeunit()
    begin
        Reset();
        Check(OneInAnotherCodeunitResult(), '[1]{"a":[]}');
    end;

    local procedure OneInAnotherCodeunitResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Other.Fill(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneThroughAnInterface()
    begin
        Reset();
        Check(OneThroughAnInterfaceResult(), '[1]{"a":[]}');
    end;

    local procedure OneThroughAnInterfaceResult(): Text
    var A: JsonArray; I: Interface "RT IFill";
    begin
        I := Other; R.Add('a', A); I.Fill(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneAfterAFailedTry()
    begin
        Reset();
        Check(OneAfterAFailedTryResult(), '[1]{"a":[]}');
    end;

    local procedure OneAfterAFailedTryResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A);
        if TryTouch(A) then;
        A.ReadFrom('[1]');
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneThroughASubscriber()
    begin
        Reset();
        Check(OneThroughASubscriberResult(), '[1]{"a":[]}');
    end;

    local procedure OneThroughASubscriberResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Pub.OnFill(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure OneGlobalThroughASubscriber()
    begin
        Reset();
        Check(OneGlobalThroughASubscriberResult(), '{"a":[],"g":[]}');
    end;

    local procedure OneGlobalThroughASubscriberResult(): Text
    begin
        R.Add('a', GlobalArray); Pub.RaiseWithGlobal(R);
        exit(Format(R));
    end;
    [Test]
    procedure OneNewInASubscriber()
    begin
        Reset();
        Check(OneNewInASubscriberResult(), '[1]{"n":[]}');
    end;

    local procedure OneNewInASubscriberResult(): Text
    begin
        exit(Pub.RaiseReplace());
    end;
    [Test]
    procedure OneLoopVariable()
    begin
        Reset();
        Check(OneLoopVariableResult(), '[{"n":1},{"n":2}]');
    end;

    local procedure OneLoopVariableResult(): Text
    var A: JsonArray; T: JsonToken;
    begin
        A.ReadFrom('[{"n":1},{"n":2}]');
        foreach T in A do
            ReadToken(T);
        exit(Format(A));
    end;
    [Test]
    procedure OneAfterExpressions()
    begin
        Reset();
        Check(OneAfterExpressionsResult(), '[1]{"a":[]}');
    end;

    local procedure OneAfterExpressionsResult(): Text
    var A: JsonArray; N: Integer;
    begin
        R.Add('a', A);
        N := A.Count() + CountOf(A); N += CountOf(Returned(A));
        if Format(A) + Format(Returned(A)) <> '[][]' then exit('changed');
        A.ReadFrom('[1]');
        exit(Format(A) + Format(R));
    end;

    [Test]
    procedure TwoReadFrom()
    begin
        Reset();
        Check(TwoReadFromResult(), '[1][1]{"a":[]}');
    end;

    local procedure TwoReadFromResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; Fill(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    [Test]
    procedure TwoTwoLevels()
    begin
        Reset();
        Check(TwoTwoLevelsResult(), '[1][1]{"a":[]}');
    end;

    local procedure TwoTwoLevelsResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; FillThrough(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    [Test]
    procedure TwoByValue()
    begin
        Reset();
        Check(TwoByValueResult(), '[1]{"a":[]}');
    end;

    local procedure TwoByValueResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); FillByValue(A);
        exit(Format(A) + Format(R));
    end;
    [Test]
    procedure TwoWriteThroughTheOther()
    begin
        Reset();
        Check(TwoWriteThroughTheOtherResult(), '[1][1]{"a":[]}');
    end;

    local procedure TwoWriteThroughTheOtherResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; FillSame(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    [Test]
    procedure TwoAssignedInTheCall()
    begin
        Reset();
        Check(TwoAssignedInTheCallResult(), '[1][1]{"a":[]}');
    end;

    local procedure TwoAssignedInTheCallResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', GlobalArray); AssignAndFill(A);
        exit(Format(A) + Format(GlobalArray) + Format(R));
    end;
    [Test]
    procedure TwoThroughASubscriber()
    begin
        Reset();
        Check(TwoThroughASubscriberResult(), '[1][1]{"a":[]}');
    end;

    local procedure TwoThroughASubscriberResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; Pub.OnFill(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    [Test]
    procedure TwoLeftByTheParameter()
    begin
        Reset();
        Check(TwoLeftByTheParameterResult(), '[][1][1]{"a":[]}');
    end;

    local procedure TwoLeftByTheParameterResult(): Text
    var A: JsonArray; Third: JsonArray;
    begin
        R.Add('a', A); Same := A; Third := A; LeaveAndFillSame(A);
        exit(Format(A) + Format(Same) + Format(Third) + Format(R));
    end;
    [Test]
    procedure OneLeftByTheParameter()
    begin
        Reset();
        Check(OneLeftByTheParameterResult(), '[][1]{"a":[]}');
    end;

    local procedure OneLeftByTheParameterResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A); Same := A; LeaveAndFillSame(A);
        exit(Format(A) + Format(Same) + Format(R));
    end;
    [Test]
    procedure TwoInAStatementBeingRun()
    begin
        Reset();
        Check(TwoInAStatementBeingRunResult(), '[1]f{"a":[]}');
    end;

    local procedure TwoInAStatementBeingRunResult(): Text
    var A: JsonArray;
    begin
        R.Add('a', A);
        exit(Shown(A, Filled(A)) + Format(R));
    end;

    local procedure Fill(var P: JsonArray)
    begin
        P.ReadFrom('[1]');
    end;

    local procedure FillEvaluate(var P: JsonArray)
    begin
        Evaluate(P, '[1]');
    end;

    local procedure SetTo(var P: JsonValue)
    begin
        P.SetValue('m');
    end;

    local procedure FillThrough(var P: JsonArray)
    begin
        Fill(P);
    end;

    local procedure FillFirst(var P: JsonArray; var Q: JsonArray)
    begin
        P.ReadFrom('[1]');
    end;

    local procedure FillSecond(var P: array[2] of JsonArray)
    begin
        P[2].ReadFrom('[1]');
    end;

    local procedure Touch(var P: JsonArray)
    begin
        if P.Count() = 0 then;
    end;

    [TryFunction]
    local procedure TryTouch(var P: JsonArray)
    begin
        if P.Count() = 0 then Error('no');
    end;

    local procedure ReadToken(var P: JsonToken)
    begin
        P.ReadFrom('"x"');
    end;

    local procedure FillByValue(P: JsonArray)
    begin
        P.ReadFrom('[1]');
    end;

    local procedure FillSame(var P: JsonArray)
    begin
        Same.ReadFrom('[1]');
    end;

    local procedure AssignAndFill(var P: JsonArray)
    begin
        P := GlobalArray;
        P.ReadFrom('[1]');
    end;

    local procedure LeaveAndFillSame(var P: JsonArray)
    var
        New: JsonArray;
    begin
        P := New;
        Same.ReadFrom('[1]');
    end;

    local procedure CountOf(P: JsonArray): Integer
    begin
        exit(P.Count());
    end;

    local procedure Returned(P: JsonArray): JsonArray
    begin
        exit(P);
    end;

    local procedure Filled(var P: JsonArray): Text
    begin
        P.ReadFrom('[1]');
        exit('f');
    end;

    local procedure Shown(P: JsonArray; T: Text): Text
    begin
        exit(Format(P) + T);
    end;


    local procedure Reset()
    begin
        Clear(R);
        Clear(GlobalArray);
        Clear(Same);
        Clear(Pub);
    end;

    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('read %1, expected %2', Got, Expected);
    end;
}

interface "RT IFill" { procedure Fill(var P: JsonArray); }
codeunit 50102 "RT Other" implements "RT IFill" {
    procedure Fill(var P: JsonArray) begin P.ReadFrom('[1]'); end;
}
codeunit 50103 "RT Pub" {
    var GlobalArray: JsonArray; Holder: JsonObject;
    [IntegrationEvent(false, false)] procedure OnFill(var P: JsonArray) begin end;
    [IntegrationEvent(true, false)] procedure OnReplace(var P: JsonArray) begin end;
    procedure RaiseWithGlobal(var R: JsonObject)
    begin
        R.Add('g', GlobalArray); OnFill(GlobalArray);
        if Format(GlobalArray) <> '[1]' then Error('not filled');
    end;
    procedure RaiseReplace(): Text
    begin
        OnReplace(GlobalArray);
        exit(Format(GlobalArray) + Format(Holder));
    end;
    procedure NewContained(Name: Text) A: JsonArray
    begin
        Holder.Add(Name, A);
    end;
    procedure Touch() begin end;
}
codeunit 50104 "RT Sub" {
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RT Pub", OnFill, '', false, false)]
    local procedure FillIt(var P: JsonArray) begin P.ReadFrom('[1]'); end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RT Pub", OnReplace, '', false, false)]
    local procedure ReplaceIt(var P: JsonArray; sender: Codeunit "RT Pub")
    begin
        P := sender.NewContained('n'); sender.Touch(); P.ReadFrom('[1]');
    end;
}
