// Main's answer kept: one Message and one Confirm handler, each raised once, so every handler runs and the test passes. In its own
// codeunit, so that no earlier refused test of "NHL Lists" marks main's pass as ran after a refusal. Probe cell F_MC_Both of corpus PR 2124.
codeunit 98643 "NHL Main Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hits: Integer;
        Seen: Text;

    [Test]
    [HandlerFunctions('MsgH1,CfmYes')]
    procedure MC_BothRaised_Passes()
    var
        Answer: Boolean;
    begin
        Message('m1');
        Answer := Confirm('q1');
        if (Hits <> 1) or (Seen <> 'H1:m1;Y:q1;') or not Answer then
            Error('read hits=%1 seen=%2 answer=%3', Hits, Seen, Answer);
    end;

    [MessageHandler]
    procedure MsgH1(Message: Text[1024])
    begin
        Hits += 1;
        Seen += 'H1:' + Message + ';';
    end;

    [ConfirmHandler]
    procedure CfmYes(Question: Text[1024]; var Reply: Boolean)
    begin
        Seen += 'Y:' + Question + ';';
        Reply := true;
    end;
}
