"""Predicts the month-end total from spending so far (Linear Regression)."""
import calendar

import numpy as np
from sklearn.linear_model import LinearRegression


def forecast_month_total(daily_totals, year, month):
    """
    daily_totals: money spent on each day so far,
                  e.g. [500, 0, 1200, 300] for days 1 to 4.
    Returns the predicted total for the whole month.
    """
    days_so_far = len(daily_totals)
    days_in_month = calendar.monthrange(year, month)[1]
    cumulative = np.cumsum(daily_totals)  # running total
    spent_so_far = float(cumulative[-1])

    # Too little data: just use the daily average
    spending_days = sum(1 for v in daily_totals if v > 0)
    if days_so_far < 3 or spending_days < 5:
        
        return spent_so_far / days_so_far * days_in_month

    # Fit a straight line: day number -> running total
    days = np.arange(1, days_so_far + 1).reshape(-1, 1)
    model = LinearRegression().fit(days, cumulative)
    predicted = float(model.predict([[days_in_month]])[0])

    # The forecast can never be less than what is already spent
    return max(predicted, spent_so_far)


if __name__ == "__main__":
    # Demo: 20 days of spending in December 2026
    demo = [800, 0, 1500, 300, 0, 2000, 450, 0, 1200, 600,
            0, 900, 3000, 250, 0, 700, 1800, 0, 500, 1027]
    total = forecast_month_total(demo, 2026, 12)
    print(f"Spent so far (20 days): Rs. {sum(demo):,.0f}")
    print(f"Predicted December total: Rs. {total:,.0f}")