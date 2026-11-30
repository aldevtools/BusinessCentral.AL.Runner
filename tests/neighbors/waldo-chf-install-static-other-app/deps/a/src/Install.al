table 61913 "FP CHS A Holder"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}

// Review of al-runner PR 9816: A imports through the port of B by number. A has no dependency on B, and B's port has no
// trigger, so none of B's code runs. On BC the import finds the port only when B is installed first.
codeunit 61912 "FP CHS A Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Holder: Record "FP CHS A Holder";
        Out: OutStream;
        Source: InStream;
    begin
        Holder.Data.CreateOutStream(Out);
        Out.WriteText('<Root><Row Code="FROM-A" Description="imported by A"/></Root>');
        Holder.Data.CreateInStream(Source);
        Xmlport.Import(61921, Source);
    end;
}
