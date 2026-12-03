// Neighbors of cells K4 and K5 of corpus PR 1749 (SqNextNoCommit.al): the key exists before the codeunit (install code,
// v0, plain Set), OnRun reads it, test a commits once and writes once, test b reads. One fact flipped per codeunit.
// K4 Module SetEncrypted.
codeunit 98151 "N15 K4 Module SetEncrypted"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB00';
        if IsolatedStorage.Contains(K, DataScope::Module) then
            if IsolatedStorage.Get(K, DataScope::Module, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB00';
        Commit(); IsolatedStorage.SetEncrypted(K, 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB00';
        if not IsolatedStorage.Contains(K, DataScope::Module) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// K5 Company Set.
codeunit 98152 "N15 K5 Company Set"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB01';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB01';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB01';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Module Set.
codeunit 98153 "N15 Module Set"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB02';
        if IsolatedStorage.Contains(K, DataScope::Module) then
            if IsolatedStorage.Get(K, DataScope::Module, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB02';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB02';
        if not IsolatedStorage.Contains(K, DataScope::Module) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Company SetEncrypted.
codeunit 98154 "N15 Company SetEncrypted"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB03';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB03';
        Commit(); IsolatedStorage.SetEncrypted(K, 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB03';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Module Delete.
codeunit 98155 "N15 Module Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB04';
        if IsolatedStorage.Contains(K, DataScope::Module) then
            if IsolatedStorage.Get(K, DataScope::Module, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB04';
        Commit(); IsolatedStorage.Delete(K, DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB04';
        if not IsolatedStorage.Contains(K, DataScope::Module) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Company Delete.
codeunit 98156 "N15 Company Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB05';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB05';
        Commit(); IsolatedStorage.Delete(K, DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB05';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// User Set.
codeunit 98157 "N15 User Set"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB06';
        if IsolatedStorage.Contains(K, DataScope::User) then
            if IsolatedStorage.Get(K, DataScope::User, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB06';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::User);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB06';
        if not IsolatedStorage.Contains(K, DataScope::User) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::User, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// CompanyAndUser Set.
codeunit 98158 "N15 CompanyAndUser Set"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB07';
        if IsolatedStorage.Contains(K, DataScope::CompanyAndUser) then
            if IsolatedStorage.Get(K, DataScope::CompanyAndUser, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB07';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::CompanyAndUser);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB07';
        if not IsolatedStorage.Contains(K, DataScope::CompanyAndUser) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::CompanyAndUser, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// No Commit.
codeunit 98159 "N15 No Commit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB08';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB08';
        IsolatedStorage.Set(K, 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB08';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Two Commits.
codeunit 98160 "N15 Two Commits"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB09';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB09';
        Commit(); Commit(); IsolatedStorage.Set(K, 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB09';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Commit After.
codeunit 98161 "N15 Commit After"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB10';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB10';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::Company); Commit();
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB10';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Two Writes.
codeunit 98162 "N15 Two Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB11';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB11';
        Commit(); IsolatedStorage.Set(K, 'v2', DataScope::Company); IsolatedStorage.Set(K, 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB11';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Code Value.
codeunit 98163 "N15 Code Value"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB12';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB12';
        Commit(); C := 'v1'; IsolatedStorage.Set(K, C, DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB12';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// SecretText Value.
codeunit 98164 "N15 SecretText Value"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB13';
        if IsolatedStorage.Contains(K, DataScope::Module) then
            if IsolatedStorage.Get(K, DataScope::Module, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB13';
        Commit(); S := 'v1'; IsolatedStorage.SetEncrypted(K, S, DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB13';
        if not IsolatedStorage.Contains(K, DataScope::Module) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Test Fails.
codeunit 98165 "N15 Test Fails"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB14';
        if IsolatedStorage.Contains(K, DataScope::Company) then
            if IsolatedStorage.Get(K, DataScope::Company, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB14';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::Company); Error('a fails on purpose');
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB14';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// Encrypted At Install.
codeunit 98166 "N15 Encrypted At Install"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    trigger OnRun()
    var
        V: Text;
    begin
        K := 'NB15';
        if IsolatedStorage.Contains(K, DataScope::Module) then
            if IsolatedStorage.Get(K, DataScope::Module, V) then;
    end;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB15';
        Commit(); IsolatedStorage.SetEncrypted(K, 'v1', DataScope::Module);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB15';
        if not IsolatedStorage.Contains(K, DataScope::Module) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Module, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}

// No Reads.
codeunit 98167 "N15 No Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    var
        K: Text;
        C: Code[10];
        S: SecretText;

    [Test]
    procedure A_Changes()
    begin
        K := 'NB16';
        Commit(); IsolatedStorage.Set(K, 'v1', DataScope::Company);
    end;

    [Test]
    procedure B_Reads()
    var
        V: Text;
    begin
        K := 'NB16';
        if not IsolatedStorage.Contains(K, DataScope::Company) then
            Error('missing');
        IsolatedStorage.Get(K, DataScope::Company, V);
        if V <> 'v0' then
            Error('got %1', V);
    end;
}
