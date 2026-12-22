# Restaurant Sales data cleaning and analysis

## Project overview
An end-to-end data analytics project focused on cleaning, transforming and analysing cafe sales data using SQL, DuckDB, Python and Streamlit.

The project handles missing values, validates sales records and presents data quality insights through an interactive dashboard.

## Business Problem
A restaurant owner exported a year of sales from the till and its a mess. It contains missing records. client wants to know which 
item makes the most revenue but we can't trust the file.
our job is to clean it!

## Data Source
- (https://www.kaggle.com/datasets/ahmedmohamed2003/restaurant-sales-dirty-data-for-cleaning-training) on kaggle.


## Tech stack
- SQL
- DuckDB
- Python
- Pandas
- Streamlit
- Plotly

## Data cleaning Techniques
- Missing value identification
- Data type conversion
- Handling inconsistent values
- Filling missing prices and quantities
- Sales total validation
- Data quality comparison before and after cleaning

## Project Structure
data_cleaning_sales/
├── data/
│   └── restaurant_sales_data.csv
├── .gitignore
├── app.py
├── db.py
├── insightsAndObservations.txt
├── queries.sql
├── requirements.txt
└── README.md
- 

## project run guide
### 1. Clone the repository
```bash
git clone https://github.com/khushic2905-hash/cafe-sales-data-cleaning.git
```

### 2. Install dependencies
```bash
pip install -r requirements.txt
```

### 3. Run the Streamlit application
```bash
streamlit run app.py
```

## Cleaning log (the rules I have applied in sql queries and reasons):
- setup_1_load_raw: In this step, load the csv data file inside the raw sales table and keeping all the columns as varchar or text because raw data have missing entries due which error can occur thats why we load all the columns in the form of text.
- setup_2_typed: since we loaded the columns as text, we need to convert each column to proper data type. I have used NULLIF for item, category and payment method columns so that if a column have a missing data it will be filled with NULL value. Remaining columns are converted to their suitable data types.
- setup_3_menu: menu table is created because we want to know unique prices for each item. I have used MODE() to calculate the most frequent price for each item so we that we dont have to guess. And the number of different prices for each item using COUNT() and DISTINCT() method.
- setup_4_filled: Now that we have converted the data type of each column and also fill the nulls wherever missing values are there.
its time to fill the columns appropriately. In step1, we use COALESCE() function to fill prices orderly(original, menu price or a calculated field). In step2, we filled items using unique prices. "I imputed missing item names using a price-based lookup from the derived menu table. Only prices associated with exactly one distinct item were considered to avoid ambiguous imputation.
- setup_5_clean: finally, created the clean sales table where NULLS are avoided so that this table can be used later on to compare which rows are dropped and also before cleaning and after cleaning. 



