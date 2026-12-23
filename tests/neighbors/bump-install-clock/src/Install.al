codeunit 50320 "IC Install First"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Checked: Record "IC Checked";
        Plain: Record "IC Plain";
        Args: Record "IC Insert Args";
        ThroughRef: Record "IC Through Ref";
        OtherPart: Record "IC Other Part";
        CopySource: Record "IC Copy Source";
        OpenWritten: Record "IC Open Written";
    begin
        Checked.Id := 1;
        Checked.Day := Today();
        Checked.Work := WorkDate();
        if Checked.Insert() then;
        Sleep(3000);
        Plain.Id := 1;
        Plain.Insert();
        Args.Id := 1;
        if Args.Insert(true) then;
        ThroughRef.Id := 1;
        if ThroughRef.Insert() then;
        OtherPart.Id := 1;
        if OtherPart.Insert() then;
        CopySource.Id := 1;
        if CopySource.Insert() then;
        OpenWritten.Id := 1;
        if OpenWritten.Insert() then;
    end;
}

codeunit 50321 "IC Install Second"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Checked: Record "IC Checked";
        SecondTable: Record "IC Second Table";
        ThroughRef: Record "IC Through Ref";
        Ref: RecordRef;
    begin
        Checked.Id := 2;
        if Checked.Insert() then;
        SecondTable.Id := 1;
        if SecondTable.Insert() then;
        ThroughRef.Id := 2;
        Ref.GetTable(ThroughRef);
        if Ref.Insert() then;
    end;

    trigger OnInstallAppPerDatabase()
    var
        OtherPart: Record "IC Other Part";
    begin
        OtherPart.Id := 2;
        OtherPart.Insert();
    end;
}

codeunit 50322 "IC Install Pair"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure One()
    var
        PairOne: Record "IC Pair One";
    begin
        PairOne.Id := 1;
        if PairOne.Insert() then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure Two()
    var
        PairTwo: Record "IC Pair Two";
    begin
        PairTwo.Id := 1;
        if PairTwo.Insert() then;
    end;
}

codeunit 50323 "IC Company Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure WriteOnOpen()
    var
        OpenWritten: Record "IC Open Written";
    begin
        OpenWritten.Id := 2;
        if OpenWritten.Insert() then;
    end;
}
