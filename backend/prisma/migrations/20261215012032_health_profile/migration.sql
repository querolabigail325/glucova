-- CreateEnum
CREATE TYPE "DiabetesStatus" AS ENUM ('TYPE_1', 'TYPE_2', 'GESTATIONAL', 'PREDIABETES', 'NO_DIAGNOSIS', 'UNKNOWN');

-- CreateEnum
CREATE TYPE "HealthGoal" AS ENUM ('MONITORING', 'CONTROL', 'PREVENTION');

-- CreateTable
CREATE TABLE "HealthProfile" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "diabetesStatus" "DiabetesStatus" NOT NULL,
    "healthGoal" "HealthGoal" NOT NULL,
    "familyHistory" BOOLEAN,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "HealthProfile_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "HealthProfile_userId_key" ON "HealthProfile"("userId");

-- AddForeignKey
ALTER TABLE "HealthProfile" ADD CONSTRAINT "HealthProfile_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
