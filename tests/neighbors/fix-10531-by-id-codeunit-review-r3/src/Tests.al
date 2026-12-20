// The app under test's by-id subscribers to System Initialization 150 (served: corpus PR 2092 SbiCodeunitTests.al:149 names the app
// under test's AIL to ANH next to the dependency apps' subscribers) and to Format Address 365.
codeunit 50700 "NB R3 Aut Subs"
{
    [EventSubscriber(ObjectType::Codeunit, 150, 'OnAfterInitialization', '', true, true)]
    local procedure Init()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Add('AutInit');
    end;

    [EventSubscriber(ObjectType::Codeunit, 150, 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Add('AutLogin');
    end;

    [EventSubscriber(ObjectType::Codeunit, 365, 'OnBeforeFormatAddr', '', false, false)]
    local procedure Before()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Add('AutId');
    end;
}

codeunit 50710 "NB R3 Tests"
{
    Subtype = Test;

    // Served (:110): a dependency app's subscribers to Format Address by name and by id (Skip flags false, false and true, true),
    // then the app under test's by id, in the order of the name form.
    [Test]
    procedure FormatAddress_DependencyAndAppUnderTest_ById_Served()
    var
        FormatAddress: Codeunit "Format Address";
        Memo: Codeunit "NB R3 Memo";
        AddrArray: array[8] of Text[100];
        Got: Text;
    begin
        Memo.Take();
        FormatAddress.FormatAddr(AddrArray, '', '', '', '', '', '', '', '', 'XQ');
        Got := Memo.Take();
        if Got <> 'DepName;DepId;DepIdSkip;AutId;' then
            Error('format address: %1', Got);
    end;

    // The app under test's by-id subscribers to System Initialization 150 let the run start (on main the raise of the event in the
    // install session refuses and no test runs).
    [Test]
    procedure SystemInitialization_AppUnderTest_ById_RunStarts()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Take();
    end;
}
