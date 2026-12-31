// Holders another app's code is the first to use: this app's login raises its own event, the second app's subscriber
// (Content.al there) calls the holder, and then this app fills it. And one holder that only this app's login changes.
table 60903 "PL Stateful"
{
    fields { field(1; No; Code[20]) { } }

    var
        Noted: Text;

    procedure Note(Which: Text)
    begin
        Noted := Which;
    end;

    procedure GetNoted(): Text
    begin
        exit(Noted);
    end;
}

codeunit 60942 "PL First By Key"
{
    SingleInstance = true;

    var
        R: array[2] of Record "PL Keyed";

    procedure Fill()
    begin
        R[2].SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R[2].SetCurrentKey(Name);
    end;

    procedure Get(): Text
    begin
        exit(R[2].CurrentKey());
    end;
}

codeunit 60943 "PL First By Order"
{
    SingleInstance = true;

    var
        R: array[2] of Record "PL Keyed";

    procedure Fill()
    begin
        R[2].SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R[2].Ascending(false);
    end;

    procedure Get(): Text
    begin
        exit(Format(R[2].Ascending()));
    end;
}

codeunit 60944 "PL First By Table Global"
{
    SingleInstance = true;

    var
        R: Record "PL Stateful";

    procedure Fill()
    begin
        R.SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R.Note('B');
    end;

    procedure Get(): Text
    begin
        exit('noted ' + R.GetNoted());
    end;
}

// The other app's first use only reads: its member codeunit is made by that call and holds what a new one holds.
codeunit 60945 "PL First Read"
{
    SingleInstance = true;

    var
        Member: Codeunit "PL Member";

    procedure Fill()
    begin
        Member.Filter('A');
    end;

    procedure Get(): Text
    begin
        exit(Member.Get());
    end;
}

// This app's login gets a row into it; the other app then inserts into a table of its own.
codeunit 60946 "PL Got"
{
    SingleInstance = true;

    var
        R: Record "PL Keyed";

    procedure Fill()
    begin
        R.No := 'GOT';
        if R.Insert() then;
        R.Get('GOT');
    end;

    procedure Get(): Text
    begin
        exit(R.No);
    end;
}

codeunit 60947 "PL First Use Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        ByKey: Codeunit "PL First By Key";
        ByOrder: Codeunit "PL First By Order";
        ByTableGlobal: Codeunit "PL First By Table Global";
        FirstRead: Codeunit "PL First Read";
        Got: Codeunit "PL Got";
    begin
        OnBeforeFill();
        ByKey.Fill();
        ByOrder.Fill();
        ByTableGlobal.Fill();
        FirstRead.Fill();
        Got.Fill();
        OnAfterFill();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeFill()
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterFill()
    begin
    end;
}
