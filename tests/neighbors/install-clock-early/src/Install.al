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
        TriggerRow: Record "IC Trigger";
        SubscriberRows: Record "IC Subscriber Rows";
        OpenRef: Record "IC Open Ref";
        OpenCopy: Record "IC Open Copy";
        Shared: Record "ICD Shared";
        CopyAlone: Record "IC Copy Alone";
        Transfer: DataTransfer;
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
        CopySource.Id := 2;
        if CopySource.Insert() then;
        Transfer.SetTables(Database::"IC Copy Source", Database::"IC Copy Alone");
        Transfer.AddFieldValue(CopySource.FieldNo(Id), CopyAlone.FieldNo(Id));
        Transfer.CopyRows();
        OpenWritten.Id := 1;
        if OpenWritten.Insert() then;
        SubscriberRows.Id := 1;
        if SubscriberRows.Insert() then;
        TriggerRow.Id := 1;
        if TriggerRow.Insert() then;
        OpenRef.Id := 1;
        if OpenRef.Insert() then;
        OpenCopy.Id := 11;
        if OpenCopy.Insert() then;
        Shared.Id := 1;
        if Shared.Insert() then;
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
        SubscriberRows: Record "IC Subscriber Rows";
        OpenRef: Record "IC Open Ref";
        OpenCopy: Record "IC Open Copy";
        Shared: Record "ICD Shared";
        Ref: RecordRef;
    begin
        SubscriberRows.Id := 2;
        if SubscriberRows.Insert() then;
        OpenRef.Id := 2;
        if OpenRef.Insert() then;
        OpenCopy.Id := 12;
        if OpenCopy.Insert() then;
        Shared.Id := 2;
        if Shared.Insert() then;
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

codeunit 50324 "IC Install Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"IC Trigger", 'OnAfterInsertEvent', '', false, false)]
    local procedure AddRow()
    var
        SubscriberRows: Record "IC Subscriber Rows";
    begin
        SubscriberRows.Id := 3;
        SubscriberRows.Insert();
    end;
}

codeunit 50325 "IC Company Open Other Forms"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure WriteOnOpen()
    var
        OpenRef: Record "IC Open Ref";
        OpenCopy: Record "IC Open Copy";
        Ref: RecordRef;
        Transfer: DataTransfer;
    begin
        OpenRef.Id := 3;
        Ref.GetTable(OpenRef);
        if Ref.Insert() then;
        // DataTransfer works in upgrade and installation code only: the test session's company open must not reach it.
        if Session.GetExecutionContext() = ExecutionContext::Install then begin
            Transfer.SetTables(Database::"IC Copy Source", Database::"IC Open Copy");
            Transfer.AddFieldValue(OpenCopy.FieldNo(Id), OpenCopy.FieldNo(Id));
            Transfer.CopyRows();
        end;
    end;
}
