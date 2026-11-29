// A partner dependency app's memo (Boolean and Integer globals, as P2XaLoginMemos.al codeunit 98490) that its own
// OnAfterLogin subscriber fills.
codeunit 58720 "PBCB Partner Memo"
{
    SingleInstance = true;

    var
        Initialized: Boolean;
        Fills: Integer;

    procedure Fill()
    begin
        Initialized := true;
        Fills += 1;
    end;

    procedure RawInitialized(): Boolean
    begin
        exit(Initialized);
    end;

    procedure RawFills(): Integer
    begin
        exit(Fills);
    end;
}

codeunit 58721 "PBCB Partner Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnAfterLogin()
    var
        Memo: Codeunit "PBCB Partner Memo";
    begin
        Memo.Fill();
    end;
}
