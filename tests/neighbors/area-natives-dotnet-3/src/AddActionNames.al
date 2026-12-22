table 51300 "NB AddAction Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

codeunit 51301 "NB AddAction Bare"
{
    procedure Fix(var ErrInfo: ErrorInfo)
    begin
    end;
}

codeunit 51302 "NB AddAction OnRun TableNo"
{
    TableNo = "NB AddAction Row";

    trigger OnRun()
    begin
    end;
}

codeunit 51307 "NB AddAction Declares ToString"
{
    procedure ToString(ErrInfo: ErrorInfo)
    begin
    end;

    procedure CompareTo(ErrInfo: ErrorInfo)
    begin
    end;
}

codeunit 51308 "NB AddAction Subtype Normal"
{
    Subtype = Normal;

    procedure Fix(var ErrInfo: ErrorInfo)
    begin
    end;
}

codeunit 51303 "NB AddAction Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Measured (corpus PR 1601, EnTErrorInfoRunAction.al RunCell_DotNetToString, RunCell_PlatformMemberNames_1 and _2).
    [Test]
    procedure Measured_ToString()
    begin
        ExpectRefused('ToString', 'Microsoft.Dynamics.Nav.Runtime.NavSession');
    end;

    [Test]
    procedure Measured_RunAsync()
    begin
        ExpectRefused('RunAsync', 'Microsoft.Dynamics.Nav.Types.DataError');
    end;

    [Test]
    procedure Measured_CreateHandle()
    begin
        ExpectRefused('CreateHandle', 'Microsoft.Dynamics.Nav.Runtime.ITreeObject');
    end;

    [Test]
    procedure Measured_CompareTo()
    begin
        ExpectRefused('CompareTo', 'Microsoft.Dynamics.Nav.Runtime.NavValue');
    end;

    [Test]
    procedure Measured_StoreToBytes()
    begin
        ExpectRefused('StoreToBytes', 'System.IO.BinaryWriter');
    end;

    // Neighbors of the five names on a codeunit that exists: each changes one fact of the measured shape. No cell: head
    // refuses (main took the action; the issue 9543 probe measures them).
    [Test]
    procedure Neighbor_LowerCaseName()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'tostring', false);
    end;

    [Test]
    procedure Neighbor_WithDescription()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'ToString', true);
    end;

    [Test]
    procedure Neighbor_CodeunitWithOnRunAndTableNo()
    begin
        ExpectTaken(Codeunit::"NB AddAction OnRun TableNo", 'CompareTo', false);
    end;

    // The five names where no codeunit exists: main's answer stays (the action is taken).
    [Test]
    procedure Neighbor_MissingCodeunit()
    begin
        ExpectTaken(51319, 'RunAsync', false);
    end;

    [Test]
    procedure Main_ToStringCodeunitZero()
    begin
        ExpectTaken(0, 'ToString', false);
    end;

    [Test]
    procedure Neighbor_TestCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction Tests", 'StoreToBytes', false);
    end;

    [Test]
    procedure Neighbor_AcceptedName()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'Equals', false);
    end;

    // A codeunit that declares a procedure of the member's name: no cell; head refuses.
    [Test]
    procedure Neighbor_CodeunitDeclaresToString()
    begin
        ExpectTaken(Codeunit::"NB AddAction Declares ToString", 'ToString', false);
    end;

    [Test]
    procedure Neighbor_CodeunitDeclaresCompareTo()
    begin
        ExpectTaken(Codeunit::"NB AddAction Declares ToString", 'CompareTo', false);
    end;

    // A codeunit of a dependency app: no cell; head refuses.
    [Test]
    procedure Neighbor_DependencyCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction Dep Bare", 'ToString', false);
    end;

    // Undeclared names BC takes on a bare codeunit of the app under test.
    [Test]
    procedure Taken_NoSuchMethod_Pinned()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'NoSuchMethod', false);
    end;

    [Test]
    procedure Taken_TrailingSpaceRun()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'Run ', false);
    end;

    [Test]
    procedure Taken_OnRunName()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'OnRun', false);
    end;

    // Names outside the five in shapes no cell measures: main's answer stays (the action is taken).
    [Test]
    procedure Neighbor_UnlistedUndeclaredName()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'NoSuchMethodTwo', false);
    end;

    [Test]
    procedure Neighbor_TakenNameLowerCase()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'equals', false);
    end;

    [Test]
    procedure Neighbor_TakenNameWithDescription()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'Equals', true);
    end;

    [Test]
    procedure Neighbor_TakenNameOnRunTableNoCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction OnRun TableNo", 'NoSuchMethod', false);
    end;

    [Test]
    procedure Neighbor_TakenNameDependencyCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction Dep Bare", 'Equals', false);
    end;

    [Test]
    procedure Neighbor_UndeclaredNameTestCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction Tests", 'NoSuchMethod', false);
    end;

    [Test]
    procedure Main_OnRunNameOnRunTableNoCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction OnRun TableNo", 'OnRun', false);
    end;

    [Test]
    procedure Main_DeclaredProcedureWithDescriptionSubtypeCodeunit()
    begin
        ExpectTaken(Codeunit::"NB AddAction Subtype Normal", 'Fix', true);
    end;

    // Main's answer stays (the action is taken): a declared procedure, also of a dependency app and in another letter case;
    // codeunit 0 and a missing id with a name that is not one of the five.
    [Test]
    procedure Main_DeclaredProcedure()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'Fix', true);
    end;

    [Test]
    procedure Main_DeclaredProcedureLowerCase()
    begin
        ExpectTaken(Codeunit::"NB AddAction Bare", 'fix', false);
    end;

    [Test]
    procedure Main_DependencyDeclaredProcedure()
    begin
        ExpectTaken(Codeunit::"NB AddAction Dep Bare", 'Fix', false);
    end;

    [Test]
    procedure Main_CodeunitZero()
    begin
        ExpectTaken(0, 'Equals', false);
    end;

    [Test]
    procedure Main_MissingCodeunit()
    begin
        ExpectTaken(51319, 'Fix', false);
    end;

    local procedure ExpectRefused(MethodName: Text; TypeName: Text)
    var
        ErrInfo: ErrorInfo;
    begin
        ErrInfo.Message := 'cell message';
        asserterror ErrInfo.AddAction('Fix it', Codeunit::"NB AddAction Bare", MethodName);
        if GetLastErrorText() <> StrSubstNo('The type %1 is unknown.', TypeName) then
            Error('text: %1', GetLastErrorText());
        if GetLastErrorCode() <> 'NotSupportedType' then
            Error('code: %1', GetLastErrorCode());
    end;

    local procedure ExpectTaken(CodeunitId: Integer; MethodName: Text; WithDescription: Boolean)
    var
        ErrInfo: ErrorInfo;
    begin
        ErrInfo.Message := 'cell message';
        if WithDescription then
            ErrInfo.AddAction('Fix it', CodeunitId, MethodName, 'Why')
        else
            ErrInfo.AddAction('Fix it', CodeunitId, MethodName);
        asserterror Error(ErrInfo);
        if GetLastErrorText() <> 'cell message' then
            Error('text: %1', GetLastErrorText());
    end;
}
