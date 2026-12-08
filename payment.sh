#!/bin/bash

####STEPS TO BE PERFORMED#####
##Script should run with root access###
##


LOGS_FOLDER="/var/log/roboshop"
sudo mkdir -p $LOGS_FOLDER
sudo chown -R ec2-user:ec2-user $LOGS_FOLDER
sudo chmod -R $LOGS_FOLDER
LOGS_FILE="$LOGS_FOLDER/$0.log"
TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
SCRIPT_DIR=$pwd
MYSQL_HOST=mysql.devopshunt.online

USERID=$(id -u)
R="\e[31m"
G="\e[32m"
Y="\e[33m"
N="\e[0m"

if [ $USERID -ne 0 ]; then
    echo -e "$R Please run the script with root access $N" | tee -a $LOGS_FILE
    exit 1
fi    

VALIDATE (){
     if [ $1 -ne 0 ]; then
        echo -e "$2 .....$R FAILURE $N" | tee -a $LOGS_FILE
        exit 1   
     else
        echo -e "$2 ...$G SUCCESS $N" |tee -a $LOGS_FILE
     fi   
}

dnf install python3 gcc python3-devel -y &>> $LOGS_FILE
VALIDATE $? "Installing Python3"

id roboshop
if [ $? -ne 0 ]; then
     useradd --system --home /app --shell /sbin/nologin --comment "roboshop system user" roboshop &>> $LOGS_FILE
     VALIDATE $? "Creating system user roboshop"
else
     echo  -e "System User Roboshop already created ... $Y SKIPPING $N"
fi          


rm -rf /app
VALIDATE $? "removing the code in folder"

rm rf /tmp/payment.zip
VALIDATE $? "Removing catalogue zip if exists"

mkdir -p /app &>> $LOGS_FILE
VALIDATE $? "creating app directory"


curl -o /tmp/payment.zip https://roboshop-artifacts.s3.amazonaws.com/payment-v3.zip &>> $LOGS_FILE
cd /app 
unzip /tmp/payment.zip &>> $LOGS_FILE
VALIDATE $? "Download and extract payment folder"

pip3 install -r requirements.txt  &>> $LOGS_FILE
VALIDATE $? "Installing the dependencies"

cp $SCRIPT_DIR/payment.service /etc/systemd/system/payment.service
VALIDATE $? "Creating custom systemctl service"

systemctl enable payment &>> $LOGS_FILE
systemctl start payment &>> $LOGS_FILE
VALIDATE $? "Restarting payment service after changes"