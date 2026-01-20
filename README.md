# Computational Intelligence – Coursework Projects

This repository contains a series of academic projects developed for the course
**Computational Intelligence**. Each folder corresponds to a specific assignment,
with clearly defined questions and implemented solutions.

The projects focus on **fuzzy systems, fuzzy control, regression, and classification**
using MATLAB and Simulink.

The goal of this repository is not only to present code, but to clearly document
**what problem was given and how it was solved**.

---

## Folder Overview and Assignment Breakdown

---

## 📁 1st-Project – Fuzzy Control System Design

### Given Task
Design a **fuzzy logic controller** for a dynamic system and study its behavior:
- under normal operating conditions
- under external disturbances

### What Was Asked
- Define fuzzy variables and rules
- Implement a fuzzy controller using a FIS
- Simulate the system in Simulink
- Analyze performance with and without disturbances

### What Was Implemented
- A complete **Fuzzy Inference System (FIS)**
- Simulink models for:
  - nominal operation
  - operation under disturbances
- MATLAB scripts to:
  - initialize parameters
  - run simulations
  - visualize system response

### Key Files
- `control_simu.slx` – main Simulink model
- `control_simu_disturbance.slx` – simulation with disturbances
- `flb.fis` – fuzzy rule base
- `project_1.m` – simulation setup and execution
- `1st_project_report_AS.pdf` – assignment report and analysis

---

## 📁 2nd-Project – Fuzzy Car Control

### Given Task
Design a **fuzzy controller for vehicle motion control** and evaluate its performance.

### What Was Asked
- Create a fuzzy controller for car dynamics
- Compare manually designed and tuned fuzzy systems
- Analyze controller performance using simulation

### What Was Implemented
- Two fuzzy controllers:
  - manually designed FIS
  - tuned/optimized FIS
- Closed-loop Simulink simulation of vehicle behavior
- MATLAB scripts for FIS creation and tuning

### Key Files
- `Car_Control.slx` – vehicle control simulation
- `FIS_Car.fis` – initial fuzzy controller
- `FIS_Car_Tuning.fis` – tuned fuzzy controller
- `create_fis_car.m` – FIS creation
- `create_FIS_Car_Tuning.m` – FIS tuning
- `2nd_project_report_AS.pdf` – assignment report

---

## 📁 3rd-Project – Regression Using Computational Intelligence

### Given Task
Apply **Computational Intelligence methods** to solve a regression problem.

### What Was Asked
- Implement regression models
- Evaluate prediction accuracy
- Compare model performance

### What Was Implemented
- MATLAB scripts implementing regression approaches
- Data processing and performance evaluation
- Error analysis and visualization

### Key Files
- `Regression_Part1_AS.m` – regression model implementation
- `Regression_Part2_AS.m` – evaluation and comparison
- `3rd_project_report_AS.pdf` – report with results

---

## 📁 4th-Project – Classification with TSK Fuzzy Systems

### Given Task
Solve **classification problems** using **Takagi–Sugeno–Kang (TSK) fuzzy models**
on real datasets.

### What Was Asked
- Design TSK fuzzy classifiers
- Apply them to real-world datasets
- Evaluate classification performance

### What Was Implemented
- TSK-based classification algorithms
- MATLAB implementations for:
  - training
  - classification
  - evaluation
- Experiments on medical and survival datasets

### Key Files
- `TSK_classify.m` – TSK classification logic
- `classification.m` – evaluation pipeline
- `epileptic_seizure_data.csv` – medical dataset
- `haberman.data` – survival dataset
- `4th_project_report_AS.pdf` – full project report

---

## Technologies Used

- MATLAB
- Simulink
- Fuzzy Logic Toolbox
- Fuzzy Inference Systems (FIS)

---

## Author

Coursework developed for the university course  
**Computational Intelligence**

---
