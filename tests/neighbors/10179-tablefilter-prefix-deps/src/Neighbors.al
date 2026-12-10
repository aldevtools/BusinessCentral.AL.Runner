// A table prefix or exact name whose winner is a dependency table the run may not have compiled (round-1 review, finding 1).
// BC picks among all tables of the app and its dependencies (corpus PR 1890, TableFilterNameResolveR1.al:1621
// LowestId_AcrossApps). Under --no-compile-cache the winner is not compiled: the runner keeps main's MetadataNotFound, never
// the own-app table ZPX Alpha Two that the prefix also names.
table 50420 "ZPX Alpha Two"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50421 "ZPX Exact Long"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50422 "ZPX Holder"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flt; TableFilter) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50425 "ZPX Neighbors"
{
    Subtype = Test;

    local procedure Ret(Value: Text): Text
    var
        H: Record "ZPX Holder";
        Ok: Boolean;
    begin
        ClearLastError();
        Ok := Evaluate(H.Flt, Value);
        exit(Format(Ok) + '|[' + Format(H.Flt) + ']|' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure NotFound(Value: Text): Text
    begin
        exit('No|[]|The value "' + Value + '" can''t be evaluated into type TableFilter. \      The metadata object Table -1 was not found.\      The application might be incompatible with the current compiler. Please unpublish the application that contains the application object Table -1 and republish it. \      Or, run a technical upgrade of the application database with the ''Force'' flag set.\    |Evaluate:MetadataNotFound');
    end;

    [Test]
    procedure DependencyTable_LowestIdPrefix_Uncompiled_KeepsMain()
    begin
        Check(Ret('ZPX Alph: No.=A'), NotFound('ZPX Alph: No.=A'));
    end;

    [Test]
    procedure DependencyTable_ExactName_Uncompiled_KeepsMain()
    begin
        Check(Ret('ZPX Exact: No.=A'), NotFound('ZPX Exact: No.=A'));
    end;
}
