// A memo of an app the relay subscriber's app depends on that is neither the login subscriber's app nor its own.
codeunit 72050 "NB Base Memo"
{
    SingleInstance = true;

    var
        Initialized: Boolean;
        Fills: Integer;

    procedure IsOn(): Boolean
    begin
        if not Initialized then begin
            Initialized := true;
            Fills += 1;
        end;
        exit(Initialized);
    end;

    procedure RawFills(): Integer
    begin
        exit(Fills);
    end;
}
