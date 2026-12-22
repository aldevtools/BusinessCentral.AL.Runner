codeunit 50750 "NB R3 Memo"
{
    SingleInstance = true;

    var
        Log: Text;

    procedure Add(Tag: Text)
    begin
        Log += Tag + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Log;
        Log := '';
    end;
}

// A dependency app's subscribers to Format Address 365 (the dependency apps XApp A, B and C of corpus PR 2092 SbiCodeunitTests.al:110):
// by name first (codeunit id 50751), by id after it (50752): BC calls them in the order of the codeunit ids.
codeunit 50751 "NB R3 Dep Name"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Format Address", 'OnBeforeFormatAddr', '', false, false)]
    local procedure Before()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Add('DepName');
    end;
}

codeunit 50752 "NB R3 Dep Id"
{
    [EventSubscriber(ObjectType::Codeunit, 365, 'OnBeforeFormatAddr', '', false, false)]
    local procedure Before()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Add('DepId');
    end;
}

codeunit 50753 "NB R3 Dep Id Skip"
{
    [EventSubscriber(ObjectType::Codeunit, 365, 'OnBeforeFormatAddr', '', true, true)]
    local procedure Before()
    var
        Memo: Codeunit "NB R3 Memo";
    begin
        Memo.Add('DepIdSkip');
    end;
}
