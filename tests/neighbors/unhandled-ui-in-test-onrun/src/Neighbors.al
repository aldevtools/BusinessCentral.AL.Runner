table 52900 "NU Seen" { fields { field(1; K; Code[20]) { } field(2; Info; Text[250]) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 52910 "NU Try Msg"
{
    trigger OnRun()
    begin
        Message('G message');
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}

// A test codeunit whose OnRun runs "NU Try Msg" and uses the result.
codeunit 52911 "NU Host Msg"
{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "NU Seen"; Try: Codeunit "NU Try Msg"; Ok: Boolean;
    begin
        ClearLastError();
        Ok := Try.Run();
        Row.K := 'Msg';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;

    [Test]
    procedure OnRunResult_Msg()
    var Row: Record "NU Seen";
    begin
        Row.Get('Msg');
    end;
}

codeunit 52913 "NU Try Confirm"
{
    trigger OnRun()
    begin
        Reply := Confirm('H confirm?', true);
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}

// A test codeunit whose OnRun runs "NU Try Confirm" and uses the result.
codeunit 52914 "NU Host Confirm"
{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "NU Seen"; Try: Codeunit "NU Try Confirm"; Ok: Boolean;
    begin
        ClearLastError();
        Ok := Try.Run();
        Row.K := 'Confirm';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;

    [Test]
    procedure OnRunResult_Confirm()
    var Row: Record "NU Seen";
    begin
        Row.Get('Confirm');
    end;
}

codeunit 52916 "NU Try StrMenu"
{
    trigger OnRun()
    begin
        if StrMenu('a,b') > 0 then;
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}

// A test codeunit whose OnRun runs "NU Try StrMenu" and uses the result.
codeunit 52917 "NU Host StrMenu"
{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "NU Seen"; Try: Codeunit "NU Try StrMenu"; Ok: Boolean;
    begin
        ClearLastError();
        Ok := Try.Run();
        Row.K := 'StrMenu';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;

    [Test]
    procedure OnRunResult_StrMenu()
    var Row: Record "NU Seen";
    begin
        Row.Get('StrMenu');
    end;
}

codeunit 52919 "NU Try Error"
{
    trigger OnRun()
    begin
        Error('E');
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}

// A test codeunit whose OnRun runs "NU Try Error" and uses the result.
codeunit 52920 "NU Host Error"
{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "NU Seen"; Try: Codeunit "NU Try Error"; Ok: Boolean;
    begin
        ClearLastError();
        Ok := Try.Run();
        Row.K := 'Error';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;

    [Test]
    procedure OnRunResult_Error()
    var Row: Record "NU Seen";
    begin
        Row.Get('Error');
    end;
}

codeunit 52922 "NU Try MsgUnguarded"
{
    trigger OnRun()
    begin
        Message('G message');
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}

// A test codeunit whose OnRun runs "NU Try MsgUnguarded" and drops the result.
codeunit 52923 "NU Host MsgUnguarded"
{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "NU Seen"; Try: Codeunit "NU Try MsgUnguarded"; Ok: Boolean;
    begin
        ClearLastError();
        Try.Run();
        Row.K := 'MsgUnguarded';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;

    [Test]
    procedure OnRunResult_MsgUnguarded()
    var Row: Record "NU Seen";
    begin
        Row.Get('MsgUnguarded');
    end;
}

codeunit 52925 "NU Try ConfirmUnguarded"
{
    trigger OnRun()
    begin
        Reply := Confirm('H confirm?', true);
    end;
    procedure Answer(): Boolean begin exit(Reply); end;
    var Reply: Boolean;
}

// A test codeunit whose OnRun runs "NU Try ConfirmUnguarded" and drops the result.
codeunit 52926 "NU Host ConfirmUnguarded"
{
    Subtype = Test;
    trigger OnRun()
    var Row: Record "NU Seen"; Try: Codeunit "NU Try ConfirmUnguarded"; Ok: Boolean;
    begin
        ClearLastError();
        Try.Run();
        Row.K := 'ConfirmUnguarded';
        Row.Info := Format(Ok) + '|' + Format(Try.Answer()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode();
        Row.Insert();
    end;

    [Test]
    procedure OnRunResult_ConfirmUnguarded()
    var Row: Record "NU Seen";
    begin
        Row.Get('ConfirmUnguarded');
    end;
}
