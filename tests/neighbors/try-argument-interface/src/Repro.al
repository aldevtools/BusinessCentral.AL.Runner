interface "IShape Try"
{
    procedure Sides(): Integer;
}

codeunit 91560 "Try Argument Repro"
{
    Subtype = Test;

    [Test]
    procedure UnsetInterface_IsTrapped()
    var
        Shape: Interface "IShape Try";
        Ok: Boolean;
    begin
        Ok := TrySides(Shape);
        if Ok then
            Error('The TryFunction returned true');
        if GetLastErrorText() <> 'Interface not initialized' then
            Error('The last error is: %1', GetLastErrorText());
    end;

    [Test]
    procedure UnsetInterface_IsTrapped_InIf()
    var
        Shape: Interface "IShape Try";
    begin
        if TrySides(Shape) then
            Error('The TryFunction returned true');
    end;

    [Test]
    procedure ErrorOfACallInTheArgument_IsTrapped()
    var
        Ok: Boolean;
    begin
        Ok := TryNumber(Raises());
        if Ok then
            Error('The TryFunction returned true');
        if GetLastErrorText() <> 'The argument raises' then
            Error('The last error is: %1', GetLastErrorText());
    end;

    [Test]
    procedure TextTooLongForTheParameter_IsTrapped()
    var
        Ok: Boolean;
        Long: Text;
    begin
        Long := 'four';
        Ok := TryShortText(Long);
        if Ok then
            Error('The TryFunction returned true');
        if GetLastErrorCode() <> 'StringLengthExceeded' then
            Error('The last error code is: %1', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TrySides(Shape: Interface "IShape Try")
    begin
        if Shape.Sides() = 0 then;
    end;

    [TryFunction]
    local procedure TryNumber(X: Integer)
    begin
    end;

    [TryFunction]
    local procedure TryShortText(X: Text[3])
    begin
    end;

    local procedure Raises(): Integer
    begin
        Error('The argument raises');
    end;
}
