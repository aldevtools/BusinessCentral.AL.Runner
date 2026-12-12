// al-runner issue 10121: an app with platform and application that also declares another app (Login C and E of corpus
// PR 1869 declare System Application and Login apps). Here the Application aggregate, its dependency and the declared
// app are stand-ins (deps/). al-runner gives its own apps the implied dependencies in every form, on main and head.
codeunit 50301 "NB Floor Declared App Tests"
{
    Subtype = Test;

    // Uses a table of the app the aggregate depends on, without declaring it.
    [Test]
    procedure UsesTableOfAggregateDependency()
    var
        Item: Record "NB Base Item";
    begin
        Item."No." := 'A';
        Item.Description := 'seen';
        Item.Insert();
        Item.Get('A');
        if Item.Description <> 'seen' then
            Error('Description: %1', Item.Description);
    end;

    // Uses a table of the declared app.
    [Test]
    procedure UsesTableOfDeclaredApp()
    var
        Holder: Record "NB Login A Holder";
    begin
        Holder."No." := 'A';
        Holder.Value := 7;
        Holder.Insert();
        Holder.Get('A');
        if Holder.Value <> 7 then
            Error('Value: %1', Holder.Value);
    end;
}
