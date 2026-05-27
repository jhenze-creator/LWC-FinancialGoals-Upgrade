@IsTest
private class FinancialGoalControllerTest {
    @IsTest
    static void getGoalsForAccount_returnsPlansGroupedWithAssociatedGoals() {
        Account accountOne = new Account(LastName = 'Morris');
        Account accountTwo = new Account(LastName = 'Parker');
        insert new List<Account>{ accountOne, accountTwo };

        FinancialPlan planA = new FinancialPlan(
            Name = 'Alpha Plan',
            AccountId = accountOne.Id
        );
        FinancialPlan planB = new FinancialPlan(
            Name = 'Retire with Financial Freedom',
            AccountId = accountOne.Id
        );
        FinancialPlan excludedPlan = new FinancialPlan(
            Name = 'Second Household Plan',
            AccountId = accountTwo.Id
        );
        insert new List<FinancialPlan>{ planB, excludedPlan, planA };

        FinancialGoal goalForA = new FinancialGoal(
            Name = 'Emergency Reserve',
            FinancialPlanId = planA.Id,
            TargetAmount = 250000,
            ActualAmount = 90000,
            TargetDate = Date.today().addYears(1)
        );
        FinancialGoal goalOne = new FinancialGoal(
            Name = 'Retirement',
            FinancialPlanId = planB.Id,
            TargetAmount = 1000000,
            ActualAmount = 350000,
            TargetDate = Date.today().addYears(10)
        );
        FinancialGoal goalTwo = new FinancialGoal(
            Name = 'Vacation Home',
            FinancialPlanId = planB.Id,
            TargetAmount = 650000,
            ActualAmount = 650000,
            TargetDate = Date.today().addYears(2)
        );
        FinancialGoal excludedGoal = new FinancialGoal(
            Name = 'Excluded Goal',
            FinancialPlanId = excludedPlan.Id,
            TargetAmount = 450000,
            ActualAmount = 50000,
            TargetDate = Date.today().addYears(4)
        );
        insert new List<FinancialGoal>{ goalForA, goalOne, goalTwo, excludedGoal };

        Test.startTest();
        FinancialGoalController.GoalsByPlanResponse results =
            FinancialGoalController.getGoalsForAccount(accountOne.Id);
        Test.stopTest();

        System.assertEquals(2, results.plans.size(), 'Expected only plans tied to selected account.');
        System.assertEquals('Alpha Plan', results.plans[0].planName, 'Plans should be alphabetically ordered.');
        System.assertEquals('Retire with Financial Freedom', results.plans[1].planName, 'Second plan should follow alphabetically.');

        System.assertEquals(1, results.plans[0].goals.size(), 'Alpha plan should contain its own goal only.');
        System.assertEquals('Emergency Reserve', results.plans[0].goals[0].name, 'Goal should map to Alpha plan.');

        System.assertEquals(2, results.plans[1].goals.size(), 'Retire plan should contain two goals.');
        System.assertEquals('Vacation Home', results.plans[1].goals[0].name, 'Goals should remain sorted by earliest target date.');
        System.assertEquals('Retirement', results.plans[1].goals[1].name, 'Second goal should be retirement.');
    }

    @IsTest
    static void getGoalsForAccount_withNullAccount_returnsEmptyList() {
        FinancialGoalController.GoalsByPlanResponse results =
            FinancialGoalController.getGoalsForAccount(null);

        System.assertEquals(0, results.plans.size(), 'Null account should return no plans.');
    }
}
