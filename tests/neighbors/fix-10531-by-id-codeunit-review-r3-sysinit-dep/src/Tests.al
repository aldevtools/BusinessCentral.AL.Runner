// An app under test subscriber by name: the login is raised in the install session and reaches the dependency app's by-id subscribers.
codeunit 50700 "NB R3 Sys Aut Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    begin
    end;
}

codeunit 50710 "NB R3 Sys Tests"
{
    Subtype = Test;

    // The same on main and on the head: a dependency app's by-id subscriber to System Initialization keeps main's answer.
    [Test]
    procedure SystemInitialization_DependencyById_SameAsMain()
    begin
    end;
}
