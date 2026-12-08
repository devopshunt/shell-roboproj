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

dnf install maven -y &>> $LOGS_FILE
VALIDATE $? "Installing Maven"

id roboshop
if [ $? -ne 0 ]; then
     useradd --system --home /app --shell /sbin/nologin --comment "roboshop system user" roboshop &>> $LOGS_FILE
     VALIDATE $? "Creating system user roboshop"
else
     echo  -e "System User Roboshop already created ... $Y SKIPPING $N"
fi          


rm -rf /app
VALIDATE $? "removing the code in folder"

rm rf /tmp/shipping.zip
VALIDATE $? "Removing catalogue zip if exists"

mkdir -p /app &>> $LOGS_FILE
VALIDATE $? "creating app directory"


curl -o /tmp/shipping.zip https://roboshop-artifacts.s3.amazonaws.com/shipping-v3.zip &>> $LOGS_FILE
cd /app 
unzip /tmp/shipping.zip &>> $LOGS_FILE
VALIDATE $? "Download and extract shipping folder"

mvn clean package  &>> $LOGS_FILE
mv target/shipping-1.0.jar shipping.jar & >> $LOGS_FILE
VALIDATE $? "Installing the dependencies"

cp $SCRIPT_DIR/shipping.service /etc/systemd/system/shipping.service
VALIDATE $? "Creating custom systemctl service"

dnf install mysql -y &>> $LOGS_FILE
VALIDATE $? "Installing Mysql Client"

mysql -h $MYSQL_HOST -u root -p RoboShop@1 -e "use cities" &>> $LOGS_FILE
if [ $? -ne 0 ]; then
   mysql -h $MYSQL_HOST -u root -p RoboShop@1 < /app/db/schema.sql
   mysql -h $MYSQL_HOST -u root -p RoboShop@1 < /app/db/app-user.sql
   mysql -h $MYSQL_HOST -u root -p RoboShop@1 < /app/db/master-data.sql
   VALIDATE $? "Data Loaded"

else
   echo -e "Data already loaded.... $Y SKIPPING $N"

fi 

systemctl enable shipping
systemctl restart shipping
VALIDATE $? "Enable and Restart Shipping custom service"
    