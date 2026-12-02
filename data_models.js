/**
 * DAY 3: DATABASE DATA MODELS COMPARATIVE SIMULATOR
 * Executable Node.js Demonstration Script
 * 
 * Compares 4 Core Data Models storing the EXACT same University Course domain:
 * 1. Hierarchical Model (Tree) -> Shows M:N duplication anomaly
 * 2. Network Model (Graph Pointers) -> Shared nodes via references
 * 3. Relational Model (Normalized Tables + Foreign Keys) -> Zero redundancy
 * 4. Document Model (JSON Embedded Documents) -> Fast single-read, denormalized
 */

console.log("=================================================");
console.log("DAY 3: COMPARATIVE DATA MODELS SIMULATOR");
console.log("=================================================\n");

// =================================================================
// 1. HIERARCHICAL DATA MODEL (Inverted Tree)
// =================================================================
console.log("--- 1. Hierarchical Model (Tree Structure) ---");
// Limitation: Student "Sameer" takes BOTH CS101 and DB202, so his record MUST be duplicated!
const hierarchicalTree = {
  university: "Tech University",
  courses: [
    {
      code: "CS101",
      title: "Algorithms",
      students: [
        { studentId: "S1", name: "Sameer", email: "sameer@uni.edu", grade: "A" },
        { studentId: "S2", name: "Alice", email: "alice@uni.edu", grade: "B+" }
      ]
    },
    {
      code: "DB202",
      title: "MySQL Data Models",
      students: [
        // DATA REDUNDANCY ANOMALY: Sameer's email/name stored twice!
        { studentId: "S1", name: "Sameer", email: "sameer@uni.edu", grade: "A+" }
      ]
    }
  ]
};

console.log("Hierarchical Tree Representation (Notice S1 duplicated across branches):");
console.log(JSON.stringify(hierarchicalTree, null, 2));

// Demonstrate Update Anomaly in Hierarchical Model
hierarchicalTree.courses[0].students[0].email = "sameer.new@uni.edu";
const emailInBranch1 = hierarchicalTree.courses[0].students[0].email;
const emailInBranch2 = hierarchicalTree.courses[1].students[0].email;
console.log(`⚠️ Update Anomaly Check: Branch 1 email="${emailInBranch1}", Branch 2 email="${emailInBranch2}" (INCONSISTENT!)\n`);

// =================================================================
// 2. RELATIONAL DATA MODEL (Normalized Tables & Junction Table)
// =================================================================
console.log("--- 2. Relational Model (Normalized Tables + Junction Table) ---");
const relationalDB = {
  students: [
    { student_id: "S1", name: "Sameer", email: "sameer.new@uni.edu" },
    { student_id: "S2", name: "Alice", email: "alice@uni.edu" }
  ],
  courses: [
    { course_code: "CS101", title: "Algorithms" },
    { course_code: "DB202", title: "MySQL Data Models" }
  ],
  // M:N Junction Table stores ONLY Foreign Keys + Relationship Attribute (grade)
  enrollments: [
    { student_id: "S1", course_code: "CS101", grade: "A" },
    { student_id: "S2", course_code: "CS101", grade: "B+" },
    { student_id: "S1", course_code: "DB202", grade: "A+" }
  ]
};

// Relational JOIN simulation (Declarative query)
function queryRelationalEnrollments(db) {
  return db.enrollments.map(en => {
    const student = db.students.find(s => s.student_id === en.student_id);
    const course = db.courses.find(c => c.course_code === en.course_code);
    return {
      studentName: student.name,
      studentEmail: student.email,
      courseCode: course.course_code,
      courseTitle: course.title,
      grade: en.grade
    };
  });
}

console.log("Normalized Relational JOIN Output (Zero redundancy, 100% consistent):");
console.table(queryRelationalEnrollments(relationalDB));

// =================================================================
// 3. DOCUMENT DATA MODEL (NoSQL JSON)
// =================================================================
console.log("\n--- 3. Document Model (JSON Self-Contained Documents) ---");
const documentCollection = [
  {
    _id: "S1",
    name: "Sameer",
    email: "sameer.new@uni.edu",
    // Embedded array of sub-documents (fast single read, no joins needed)
    enrolled_courses: [
      { code: "CS101", title: "Algorithms", grade: "A" },
      { code: "DB202", title: "MySQL Data Models", grade: "A+" }
    ]
  },
  {
    _id: "S2",
    name: "Alice",
    email: "alice@uni.edu",
    enrolled_courses: [
      { code: "CS101", title: "Algorithms", grade: "B+" }
    ]
  }
];
console.log("Document Collection (Optimized for single-entity aggregate reads):");
console.log(JSON.stringify(documentCollection[0], null, 2));

// =================================================================
// 4. GRAPH DATA MODEL (Nodes & Directed Edges)
// =================================================================
console.log("\n--- 4. Graph Model (Nodes & Edges) ---");
const graphDB = {
  nodes: {
    S1: { label: "Student", name: "Sameer" },
    S2: { label: "Student", name: "Alice" },
    CS101: { label: "Course", title: "Algorithms" },
    DB202: { label: "Course", title: "MySQL Data Models" }
  },
  edges: [
    { from: "S1", type: "ENROLLED_IN", to: "CS101", props: { grade: "A" } },
    { from: "S2", type: "ENROLLED_IN", to: "CS101", props: { grade: "B+" } },
    { from: "S1", type: "ENROLLED_IN", to: "DB202", props: { grade: "A+" } },
    { from: "DB202", type: "HAS_PREREQUISITE", to: "CS101", props: { minGrade: "B" } }
  ]
};

// Graph Traversal: Find prerequisites & students in 1 hop
const db202Prereqs = graphDB.edges
  .filter(e => e.from === "DB202" && e.type === "HAS_PREREQUISITE")
  .map(e => graphDB.nodes[e.to].title);
console.log("Graph Traversal — Prerequisites for DB202:", db202Prereqs);

console.log("\n=================================================");
console.log("✅ Day 3 Data Models Simulator Completed Cleanly!");
console.log("=================================================");
